import 'package:albert/features/login/data/services/account_sync_service.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:flutter_test/flutter_test.dart';

LocalAccountSnapshot _local({
  String? uid,
  int routines = 0,
  int exercisesPerRoutine = 2,
  int sessions = 0,
}) =>
    LocalAccountSnapshot(
      previousUid: uid,
      existingProfile: null,
      routines: List.generate(
        routines,
        (i) => Routine(
          id: '$i',
          name: 'R$i',
          icon: '🔥',
          createdAt: DateTime(2026),
          exercises: List.generate(
            exercisesPerRoutine,
            (j) => Exercise(name: 'Ex $j', sets: 3, reps: 10, kg: 20),
          ),
        ),
      ),
      sessions: List.generate(
        sessions,
        (i) => WorkoutSession(
          id: 's$i',
          routineId: '0',
          routineName: 'R0',
          startedAt: DateTime(2026),
          finishedAt: DateTime(2026),
          exercises: const [],
        ),
      ),
      onboardingProfile: null,
      onboardingStep: 0,
    );

CloudAccountSnapshot _cloud({
  int routines = 0,
  int exercisesPerRoutine = 2,
  int sessions = 0,
  Map<String, dynamic>? userData,
}) =>
    CloudAccountSnapshot(
      userData: userData,
      remoteProfile: null,
      routines: List.generate(
        routines,
        (i) => Routine(
          id: 'c$i',
          name: 'Cloud $i',
          icon: '💪',
          createdAt: DateTime(2026),
          exercises: List.generate(
            exercisesPerRoutine,
            (j) => Exercise(name: 'Ex $j', sets: 3, reps: 10, kg: 20),
          ),
        ),
      ),
      routineDocIds: {for (var i = 0; i < routines; i++) 'c$i'},
      sessions: List.generate(
        sessions,
        (i) => WorkoutSession(
          id: 'cs$i',
          routineId: 'c0',
          routineName: 'Cloud 0',
          startedAt: DateTime(2026),
          finishedAt: DateTime(2026),
          exercises: const [],
        ),
      ),
      sessionDocIds: {for (var i = 0; i < sessions; i++) 'cs$i'},
      onboardingProfile: null,
      onboardingStateProfile: null,
      onboardingStep: 0,
    );

void main() {
  group('resolveSyncDecision', () {
    test('both local and cloud have workouts -> prompt conflict', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: true, hasCloudData: true),
        SyncDecision.promptConflict,
      );
    });
    test('only cloud has workouts -> pull cloud to local', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: false, hasCloudData: true),
        SyncDecision.pullCloudToLocal,
      );
    });
    test('only local has workouts (0 cloud workouts) -> push local to cloud', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: true, hasCloudData: false),
        SyncDecision.pushLocalToCloud,
      );
    });
    test('neither -> fresh account', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: false, hasCloudData: false),
        SyncDecision.freshAccount,
      );
    });
  });

  group('0 cloud workouts with leftover sessions or onboarding', () {
    test('local workout + 0 cloud workouts (even with cloud sessions) -> auto override cloud without popup', () {
      final local = _local(routines: 1);
      final cloud = _cloud(
        routines: 0,
        sessions: 3,
        userData: {'onboarded': true},
      );

      expect(cloud.validWorkoutCount, 0);
      expect(cloud.hasMeaningfulData, isFalse);
      expect(
        AccountSyncService.resolveSyncDecision(
          hasLocalData: local.hasGuestDataForUser('u1'),
          hasCloudData: cloud.hasMeaningfulData,
          hasCloudOnboarding: cloud.hasOnboardingData,
        ),
        SyncDecision.pushLocalToCloud,
      );
    });

    test('0 local workouts + 0 cloud workouts + cloud onboarding/sessions -> restore cloud silently', () {
      final local = _local(routines: 0);
      final cloud = _cloud(
        routines: 0,
        sessions: 2,
        userData: {'onboarded': true},
      );

      expect(
        AccountSyncService.resolveSyncDecision(
          hasLocalData: local.hasGuestDataForUser('u1'),
          hasCloudData: cloud.hasMeaningfulData,
          hasCloudOnboarding: cloud.hasOnboardingData,
        ),
        SyncDecision.pullCloudToLocal,
      );
    });

    test('empty shell routine with 0 exercises does not count as a workout', () {
      final local = _local(routines: 1, exercisesPerRoutine: 0);
      final cloud = _cloud(routines: 1, exercisesPerRoutine: 0);

      expect(local.validWorkoutCount, 0);
      expect(local.hasGuestDataForUser('u1'), isFalse);
      expect(cloud.validWorkoutCount, 0);
      expect(cloud.hasMeaningfulData, isFalse);
    });
  });

  group('resolveCloudOnboarded', () {
    test('explicit false is respected', () {
      expect(
        AccountSyncService.resolveCloudOnboarded(
          userData: {'onboarded': false},
          onboardingProfile: null,
          cloudRoutinesCount: 3,
          cloudSessionsCount: 0,
        ),
        isFalse,
      );
    });
    test('missing flag is healed when routines exist', () {
      expect(
        AccountSyncService.resolveCloudOnboarded(
          userData: {'uid': 'x'},
          onboardingProfile: null,
          cloudRoutinesCount: 1,
          cloudSessionsCount: 0,
        ),
        isTrue,
      );
    });
    test('missing flag uses completed onboarding profile', () {
      const profile = OnboardingProfile(
        goal: 'Strength',
        experienceLevel: 'Beginner',
        daysPerWeek: 3,
        sessionMinutes: 45,
        place: 'Full Gym',
        limitations: [],
        limitationNote: '',
        completed: true,
      );
      expect(
        AccountSyncService.resolveCloudOnboarded(
          userData: null,
          onboardingProfile: profile,
          cloudRoutinesCount: 0,
          cloudSessionsCount: 0,
        ),
        isTrue,
      );
    });
  });

  group('LocalAccountSnapshot.hasGuestDataForUser', () {
    test('guest routines with exercises count as local data', () {
      expect(_local(routines: 2).hasGuestDataForUser('u1'), isTrue);
    });
    test('sessions alone with 0 routines do not trigger workout conflict', () {
      expect(_local(routines: 0, sessions: 2).hasGuestDataForUser('u1'), isFalse);
    });
    test('data owned by the same signed-in user is not guest data', () {
      expect(_local(uid: 'u1', routines: 2).hasGuestDataForUser('u1'), isFalse);
    });
    test('data owned by another account counts as local data', () {
      expect(_local(uid: 'u2', routines: 2).hasGuestDataForUser('u1'), isTrue);
    });
  });
}
