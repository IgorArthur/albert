import 'package:albert/core/usecases/usecase.dart';
import 'package:albert/features/coach/presentation/controllers/coach_controller.dart';
import 'package:albert/features/login/domain/entities/auth_user.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_local_datasource.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_remote_datasource.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:albert/features/profile/data/models/user_profile_model.dart';
import 'package:albert/features/profile/domain/models/user_profile.dart';
import 'package:albert/features/profile/domain/repositories/profile_repository.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/data/models/workout_model.dart';
import 'package:albert/features/workouts/domain/usecases/get_workouts.dart';
import 'package:albert/features/workouts/presentation/controllers/workout_controller.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

enum SyncDecision {
  promptConflict,
  pullCloudToLocal,
  pushLocalToCloud,
  freshAccount,
}

enum SyncConflictChoice {
  overrideLocalWithCloud,
  overrideCloudWithLocal,
}

class LocalAccountSnapshot {
  const LocalAccountSnapshot({
    required this.previousUid,
    required this.existingProfile,
    required this.routines,
    required this.sessions,
    required this.onboardingProfile,
    required this.onboardingStep,
  });

  final String? previousUid;
  final UserProfile? existingProfile;
  final List<Routine> routines;
  final List<WorkoutSession> sessions;
  final OnboardingProfile? onboardingProfile;
  final int onboardingStep;

  /// Count of routines that contain at least one exercise.
  int get validWorkoutCount =>
      routines.where((r) => r.exercises.isNotEmpty).length;

  bool hasGuestDataForUser(String signedInUid) {
    final ownedBySameUser = previousUid != null &&
        previousUid!.isNotEmpty &&
        previousUid == signedInUid;
    if (ownedBySameUser) return false;
    return validWorkoutCount > 0;
  }
}

class CloudAccountSnapshot {
  const CloudAccountSnapshot({
    required this.userData,
    required this.remoteProfile,
    required this.routines,
    required this.routineDocIds,
    required this.sessions,
    required this.sessionDocIds,
    required this.onboardingProfile,
    required this.onboardingStateProfile,
    required this.onboardingStep,
  });

  final Map<String, dynamic>? userData;
  final UserProfile? remoteProfile;
  final List<Routine> routines;
  final Set<String> routineDocIds;
  final List<WorkoutSession> sessions;
  final Set<String> sessionDocIds;
  final OnboardingProfile? onboardingProfile;
  final OnboardingProfile? onboardingStateProfile;
  final int onboardingStep;

  /// Count of cloud routines that contain at least one exercise.
  int get validWorkoutCount =>
      routines.where((r) => r.exercises.isNotEmpty).length;

  bool get hasMeaningfulData => AccountSyncService.hasMeaningfulCloudData(
        cloudRoutinesCount: validWorkoutCount,
      );

  bool get hasOnboardingData => AccountSyncService.hasCloudOnboardingData(
        userData: userData,
        hasOnboardingProfileDoc: onboardingProfile != null,
        cloudSessionsCount: sessions.length,
      );

  bool get effectiveOnboarded => AccountSyncService.resolveCloudOnboarded(
        userData: userData,
        onboardingProfile: onboardingProfile,
        cloudRoutinesCount: routines.length,
        cloudSessionsCount: sessions.length,
      );
}

class AccountSyncService {
  AccountSyncService({
    FirebaseFirestore? firestore,
    ProfileRepository? profileRepository,
    OnboardingLocalDataSource? onboardingLocal,
    OnboardingRemoteDataSource? onboardingRemote,
  })  : _firestore = firestore,
        _profileRepository = profileRepository,
        _onboardingLocal = onboardingLocal,
        _onboardingRemote = onboardingRemote;

  final FirebaseFirestore? _firestore;
  final ProfileRepository? _profileRepository;
  final OnboardingLocalDataSource? _onboardingLocal;
  final OnboardingRemoteDataSource? _onboardingRemote;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;
  ProfileRepository get _profiles =>
      _profileRepository ?? Get.find<ProfileRepository>();
  OnboardingLocalDataSource get _localOnboarding =>
      _onboardingLocal ?? OnboardingLocalDataSourceImpl();
  OnboardingRemoteDataSource get _remoteOnboarding =>
      _onboardingRemote ?? OnboardingRemoteDataSourceImpl();

  /// Pure decision matrix for unit testing and login orchestration.
  /// [hasLocalData] / [hasCloudData] = whether local / cloud has at least 1
  /// workout routine with exercises. Only when BOTH sides have workouts do we
  /// show the override conflict dialog; if cloud has 0 workouts and local has
  /// workouts, local automatically overrides cloud.
  static SyncDecision resolveSyncDecision({
    required bool hasLocalData,
    required bool hasCloudData,
    bool hasCloudOnboarding = false,
  }) {
    if (hasLocalData && hasCloudData) return SyncDecision.promptConflict;
    if (!hasLocalData && hasCloudData) return SyncDecision.pullCloudToLocal;
    if (hasLocalData && !hasCloudData) return SyncDecision.pushLocalToCloud;
    if (hasCloudOnboarding) return SyncDecision.pullCloudToLocal;
    return SyncDecision.freshAccount;
  }

  /// Only non-empty cloud workout routines count as conflicting cloud data.
  /// Leftover session history or onboarding flags with 0 cloud workouts must
  /// never trigger the conflict popup.
  static bool hasMeaningfulCloudData({
    required int cloudRoutinesCount,
  }) =>
      cloudRoutinesCount > 0;

  static bool hasCloudOnboardingData({
    required Map<String, dynamic>? userData,
    required bool hasOnboardingProfileDoc,
    int cloudSessionsCount = 0,
  }) =>
      hasOnboardingProfileDoc ||
      userData?['onboarded'] == true ||
      cloudSessionsCount > 0;

  /// Resolves whether a cloud account has completed onboarding, respecting an
  /// explicit `onboarded: false` flag while healing accounts whose `onboarded`
  /// field was missing even though routines/profile already exist.
  static bool resolveCloudOnboarded({
    required Map<String, dynamic>? userData,
    required OnboardingProfile? onboardingProfile,
    required int cloudRoutinesCount,
    required int cloudSessionsCount,
  }) {
    final rawFlag = userData?['onboarded'];
    if (rawFlag is bool) return rawFlag;
    return (onboardingProfile?.completed == true) ||
        cloudRoutinesCount > 0 ||
        cloudSessionsCount > 0;
  }

  Future<LocalAccountSnapshot> inspectLocalState() async {
    final rawUser = boxAuth.get('user');
    String? previousUid;
    UserProfile? existingProfile;
    if (rawUser is Map) {
      final map = Map<String, dynamic>.from(rawUser);
      previousUid = map['uid'] as String?;
      existingProfile = UserProfileModel.fromJson(map);
    }

    final localRoutines = boxRoutines.values
        .whereType<Routine>()
        .map(_cloneRoutine)
        .toList();
    final localSessions = boxWorkoutSessions.values
        .whereType<WorkoutSession>()
        .map(_cloneSession)
        .toList();

    final onboardingProfile = await _localOnboarding.getCachedProfile();
    final onboardingStep = await _localOnboarding.getSavedStep();

    return LocalAccountSnapshot(
      previousUid: previousUid,
      existingProfile: existingProfile,
      routines: localRoutines,
      sessions: localSessions,
      onboardingProfile: onboardingProfile,
      onboardingStep: onboardingStep,
    );
  }

  Future<CloudAccountSnapshot> fetchCloudSnapshot(String uid) async {
    final userDocRef = _db.collection('users').doc(uid);

    final results = await Future.wait([
      userDocRef.get(),
      userDocRef.collection('routines').get(),
      userDocRef.collection('sessions').get(),
      userDocRef.collection('onboarding').doc('profile').get(),
    ]);

    final userSnap = results[0] as DocumentSnapshot<Map<String, dynamic>>;
    final routinesSnap = results[1] as QuerySnapshot<Map<String, dynamic>>;
    final sessionsSnap = results[2] as QuerySnapshot<Map<String, dynamic>>;
    final onboardingSnap =
        results[3] as DocumentSnapshot<Map<String, dynamic>>;

    final userData = userSnap.data();
    UserProfile? remoteProfile;
    if (userSnap.exists && userData != null && userData['uid'] != null) {
      remoteProfile = UserProfileModel.fromJson(userData);
    }

    final routines = <Routine>[];
    final routineDocIds = <String>{};
    for (final doc in routinesSnap.docs) {
      routineDocIds.add(doc.id);
      final data = Map<String, dynamic>.from(doc.data());
      data.putIfAbsent('id', () => doc.id);
      routines.add(routineFromMap(data));
    }

    final sessions = <WorkoutSession>[];
    final sessionDocIds = <String>{};
    for (final doc in sessionsSnap.docs) {
      sessionDocIds.add(doc.id);
      sessions.add(_sessionFromMap(doc.data(), fallbackId: doc.id));
    }

    OnboardingProfile? onboardingProfile;
    if (onboardingSnap.exists && onboardingSnap.data() != null) {
      onboardingProfile = OnboardingProfile.fromJson(onboardingSnap.data()!);
    }

    OnboardingProfile? onboardingStateProfile;
    int onboardingStep = 0;
    final rawState = userData?['onboarding_state'];
    if (rawState is Map) {
      final stateMap = Map<String, dynamic>.from(rawState);
      onboardingStep = (stateMap['currentStep'] as num?)?.toInt() ?? 0;
      onboardingStateProfile = OnboardingProfile.fromJson(stateMap);
    }

    return CloudAccountSnapshot(
      userData: userData,
      remoteProfile: remoteProfile,
      routines: routines,
      routineDocIds: routineDocIds,
      sessions: sessions,
      sessionDocIds: sessionDocIds,
      onboardingProfile: onboardingProfile,
      onboardingStateProfile: onboardingStateProfile,
      onboardingStep: onboardingStep,
    );
  }

  /// Replaces local Hive data with the user's Firestore data.
  /// Returns `true` if onboarding is complete (navigate to Home).
  Future<bool> applyCloudOverridesLocal({
    required AuthUser user,
    required CloudAccountSnapshot cloud,
  }) async {
    // 1. Clear local guest storage
    await boxRoutines.clear();
    await boxWorkoutSessions.clear();
    await boxActiveSession.clear();
    await _localOnboarding.clear();
    await _clearWorkoutCacheBox();
    await _clearOptionalBox('coachChatBox');

    // 2. Save merged cloud profile (preserving remote height/weight/avatar/dob)
    final base = cloud.remoteProfile;
    final mergedProfile = UserProfile(
      uid: user.uid,
      email: user.email.isNotEmpty ? user.email : (base?.email ?? ''),
      displayName: user.displayName.isNotEmpty
          ? user.displayName
          : (base?.displayName ?? 'Athlete'),
      photoUrl:
          user.photoUrl.isNotEmpty ? user.photoUrl : (base?.photoUrl ?? ''),
      avatar: base?.avatar ?? '💪',
      heightCm: base?.heightCm ?? 180.0,
      weightKg: base?.weightKg ?? 75.0,
      dateOfBirth: base?.dateOfBirth ?? DateTime(1998, 10, 24),
    );
    await _profiles.saveProfile(mergedProfile);

    // 3. Populate local Hive boxes from cloud snapshot
    for (final r in cloud.routines) {
      await boxRoutines.put(r.id, r);
    }
    for (final s in cloud.sessions) {
      await boxWorkoutSessions.put(s.id, s);
    }

    // 4. Sync onboarding state locally (and heal missing `onboarded` flag if needed)
    final onboarded = cloud.effectiveOnboarded;
    final profileToCache =
        cloud.onboardingProfile ?? cloud.onboardingStateProfile;
    if (profileToCache != null) {
      final normalized = OnboardingProfile(
        goal: profileToCache.goal,
        sport: profileToCache.sport,
        experienceLevel: profileToCache.experienceLevel,
        daysPerWeek: profileToCache.daysPerWeek,
        sessionMinutes: profileToCache.sessionMinutes,
        place: profileToCache.place,
        limitations: profileToCache.limitations,
        limitationNote: profileToCache.limitationNote,
        completed: onboarded,
        disclaimerAcceptedAt: profileToCache.disclaimerAcceptedAt,
      );
      if (onboarded) {
        await _localOnboarding.cacheProfile(normalized);
      } else {
        await _localOnboarding.saveStepState(cloud.onboardingStep, normalized);
      }
    }
    if (onboarded && cloud.userData?['onboarded'] == null) {
      try {
        await _db
            .collection('users')
            .doc(user.uid)
            .set({'onboarded': true}, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error healing onboarded flag: $e');
      }
    }

    // 5. Refresh in-memory controllers
    await _refreshControllersAfterCloudPull();
    return onboarded;
  }

  /// Replaces Firestore data with the workouts/sessions/onboarding created locally.
  /// Returns `true` if onboarding is complete (navigate to Home).
  Future<bool> applyLocalOverridesCloud({
    required AuthUser user,
    required LocalAccountSnapshot local,
    required CloudAccountSnapshot cloud,
  }) async {
    final userDocRef = _db.collection('users').doc(user.uid);

    // 1. Save merged local profile
    final base = local.existingProfile;
    final mergedProfile = UserProfile(
      uid: user.uid,
      email: user.email.isNotEmpty ? user.email : (base?.email ?? ''),
      displayName: user.displayName.isNotEmpty
          ? user.displayName
          : (base?.displayName ?? 'Athlete'),
      photoUrl:
          user.photoUrl.isNotEmpty ? user.photoUrl : (base?.photoUrl ?? ''),
      avatar: base?.avatar ?? '💪',
      heightCm: base?.heightCm ?? 180.0,
      weightKg: base?.weightKg ?? 75.0,
      dateOfBirth: base?.dateOfBirth ?? DateTime(1998, 10, 24),
    );
    await _profiles.saveProfile(mergedProfile);

    // 2. Replace cloud routines with local routines
    final localRoutineIds = local.routines.map((r) => r.id).toSet();
    final routinesCol = userDocRef.collection('routines');
    for (final remoteId in cloud.routineDocIds) {
      if (!localRoutineIds.contains(remoteId)) {
        await routinesCol.doc(remoteId).delete();
      }
    }
    for (final r in local.routines) {
      await routinesCol.doc(r.id).set(routineToMap(r));
    }

    // 3. Replace cloud sessions with local sessions
    final localSessionIds = local.sessions.map((s) => s.id).toSet();
    final sessionsCol = userDocRef.collection('sessions');
    for (final remoteId in cloud.sessionDocIds) {
      if (!localSessionIds.contains(remoteId)) {
        await sessionsCol.doc(remoteId).delete();
      }
    }
    for (final s in local.sessions) {
      await sessionsCol.doc(s.id).set(_sessionToMap(s));
    }

    // 4. Override cloud onboarding state with local onboarding state
    final localCompleted =
        (local.onboardingProfile?.completed == true) || local.routines.isNotEmpty;
    final baseOnboarding = local.onboardingProfile;
    final effectiveOnboarding = OnboardingProfile(
      goal: baseOnboarding?.goal ?? 'General fitness',
      sport: baseOnboarding?.sport,
      experienceLevel: baseOnboarding?.experienceLevel ?? 'Beginner',
      daysPerWeek: baseOnboarding?.daysPerWeek ?? 3,
      sessionMinutes: baseOnboarding?.sessionMinutes ?? 45,
      place: baseOnboarding?.place ?? 'Full Gym',
      limitations: baseOnboarding?.limitations ?? const [],
      limitationNote: baseOnboarding?.limitationNote ?? '',
      completed: localCompleted,
      disclaimerAcceptedAt: baseOnboarding?.disclaimerAcceptedAt,
    );

    await _localOnboarding.cacheProfile(effectiveOnboarding);
    await _remoteOnboarding.saveProfile(effectiveOnboarding);

    // 5. Refresh in-memory controllers from local truth & sync stats to Firestore
    await _refreshControllersAfterLocalPush();
    return localCompleted;
  }

  /// Initializes a brand-new account when neither local nor cloud data exists.
  Future<bool> initializeFreshAccount({
    required AuthUser user,
    required LocalAccountSnapshot local,
  }) async {
    await _localOnboarding.clear();
    final base = local.existingProfile;
    final profile = UserProfile(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName.isNotEmpty ? user.displayName : 'Athlete',
      photoUrl: user.photoUrl,
      avatar: base?.avatar ?? '💪',
      heightCm: base?.heightCm ?? 180.0,
      weightKg: base?.weightKg ?? 75.0,
      dateOfBirth: base?.dateOfBirth ?? DateTime(1998, 10, 24),
    );
    await _profiles.saveProfile(profile);
    _resetOnboardingController();
    if (Get.isRegistered<ProfileController>()) {
      ProfileController.to.loadUserFromStorage();
    }
    if (Get.isRegistered<CoachController>()) {
      await Get.find<CoachController>().reloadForAuthChange();
    }
    return false;
  }

  Future<void> _refreshControllersAfterCloudPull() async {
    _resetOnboardingController();
    if (Get.isRegistered<SessionController>()) {
      SessionController.to.activeSession.value = null;
      SessionController.to.pendingSession.value = null;
    }
    if (Get.isRegistered<ProfileController>()) {
      ProfileController.to.loadUserFromStorage();
    }
    if (Get.isRegistered<WorkoutsController>()) {
      WorkoutsController.to.reloadLocalOnly();
    }
    if (Get.isRegistered<GetWorkouts>()) {
      try {
        await Get.find<GetWorkouts>().call(NoParams());
      } catch (e) {
        debugPrint('Error during workout hydration: $e');
      }
    }
    if (Get.isRegistered<WorkoutController>()) {
      Get.find<WorkoutController>().loadWorkouts();
    }
    if (Get.isRegistered<ProgressController>()) {
      await ProgressController.to.fetchProgressFromRemote();
      await ProgressController.to.fetchFilteredSessionsFromRemote();
    }
    if (Get.isRegistered<CoachController>()) {
      await Get.find<CoachController>().reloadForAuthChange();
    }
  }

  Future<void> _refreshControllersAfterLocalPush() async {
    _resetOnboardingController();
    if (Get.isRegistered<ProfileController>()) {
      ProfileController.to.loadUserFromStorage();
    }
    if (Get.isRegistered<WorkoutsController>()) {
      WorkoutsController.to.reloadLocalOnly();
    }
    if (Get.isRegistered<WorkoutController>()) {
      Get.find<WorkoutController>().loadWorkouts();
    }
    if (Get.isRegistered<ProgressController>()) {
      await ProgressController.to.reloadFromLocalOnly();
      await ProgressController.to.syncProgressToFirestore();
    }
    if (Get.isRegistered<CoachController>()) {
      await Get.find<CoachController>().reloadForAuthChange();
    }
  }

  void _resetOnboardingController() {
    if (Get.isRegistered<OnboardingController>()) {
      Get.delete<OnboardingController>(force: true);
    }
  }

  Future<void> _clearWorkoutCacheBox() async {
    try {
      if (Hive.isBoxOpen('workoutCacheBox')) {
        await Hive.box<WorkoutModel>('workoutCacheBox').clear();
      }
    } catch (e) {
      debugPrint('Error clearing workoutCacheBox: $e');
    }
  }

  Future<void> _clearOptionalBox(String name) async {
    try {
      if (Hive.isBoxOpen(name)) {
        await Hive.box(name).clear();
      }
    } catch (e) {
      debugPrint('Error clearing box $name: $e');
    }
  }

  static Routine _cloneRoutine(Routine r) => Routine(
        id: r.id,
        name: r.name,
        icon: r.icon,
        createdAt: r.createdAt,
        exercises: r.exercises
            .map((e) => Exercise(
                  name: e.name,
                  sets: e.sets,
                  reps: e.reps,
                  kg: e.kg,
                  bisetWith: e.bisetWith,
                ))
            .toList(),
      );

  static WorkoutSession _cloneSession(WorkoutSession s) => WorkoutSession(
        id: s.id,
        routineId: s.routineId,
        routineName: s.routineName,
        startedAt: s.startedAt,
        finishedAt: s.finishedAt,
        exercises: s.exercises
            .map((e) => Exercise(
                  name: e.name,
                  sets: e.sets,
                  reps: e.reps,
                  kg: e.kg,
                  bisetWith: e.bisetWith,
                ))
            .toList(),
      );

  static Map<String, dynamic> _sessionToMap(WorkoutSession session) => {
        'id': session.id,
        'routineId': session.routineId,
        'routineName': session.routineName,
        'startedAt': session.startedAt.toIso8601String(),
        'finishedAt': session.finishedAt?.toIso8601String(),
        'status': session.finishedAt != null ? 'finished' : 'in_progress',
        'exercises': session.exercises
            .map((e) => {
                  'name': e.name,
                  'sets': e.sets,
                  'reps': e.reps,
                  'kg': e.kg,
                  if (e.bisetWith != null) 'bisetWith': e.bisetWith,
                })
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

  static WorkoutSession _sessionFromMap(
    Map<String, dynamic> data, {
    String? fallbackId,
  }) {
    final exercisesData = data['exercises'] as List<dynamic>? ?? [];
    final exercises = exercisesData.map((e) {
      final map = Map<String, dynamic>.from(e as Map);
      return Exercise(
        name: map['name'] as String? ?? '',
        sets: (map['sets'] as num? ?? 0).toInt(),
        reps: (map['reps'] as num? ?? 0).toInt(),
        kg: (map['kg'] as num? ?? 0).toDouble(),
        bisetWith: (map['bisetWith'] as num?)?.toInt(),
      );
    }).toList();

    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      return DateTime.now();
    }

    return WorkoutSession(
      id: data['id'] as String? ??
          fallbackId ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      routineId: data['routineId'] as String? ?? '',
      routineName: data['routineName'] as String? ?? '',
      startedAt: parseDate(data['startedAt']),
      finishedAt:
          data['finishedAt'] != null ? parseDate(data['finishedAt']) : null,
      exercises: exercises,
    );
  }
}
