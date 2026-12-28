import 'dart:async';

import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/go_router/files/routes.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/domain/entities/workout.dart';
import 'package:albert/features/workouts/domain/usecases/add_workout.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

class SessionController extends GetxController with WidgetsBindingObserver {
  static SessionController get to => Get.find();

  static const _snapshotKey = 'snapshot';
  static const _staleGapThreshold = Duration(hours: 2);

  // ── State ─────────────────────────────────────────────────────────────────

  final Rx<WorkoutSession?> activeSession = Rx(null);
  final RxSet<int> completedIndices = <int>{}.obs;
  final RxInt elapsedSeconds = 0.obs;

  Timer? _timer;
  DateTime? _pausedAt;
  int _forgottenGapSeconds = 0;
  bool _restorePromptShown = false;

  /// Whether the session page is currently on screen. The timer only runs
  /// while the page is visible and the app is in the foreground.
  bool _pageVisible = false;

  /// The session the user should resume: the one running in memory, or the
  /// most recent unfinished session found in storage. Null when none.
  final Rx<WorkoutSession?> pendingSession = Rx(null);

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _refreshPending();
    boxWorkoutSessions.listenable().addListener(_refreshPending);
    ever(activeSession, (_) => _refreshPending());
  }

  List<WorkoutSession> _unfinishedSessions() {
    final list = boxWorkoutSessions.values
        .whereType<WorkoutSession>()
        .where((s) => s.finishedAt == null)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt)); // newest first
    return list;
  }

  void _refreshPending() {
    final unfinished = _unfinishedSessions();
    pendingSession.value = activeSession.value ??
        (unfinished.isNotEmpty ? unfinished.first : null);
  }

  /// Removes every unfinished session except [keepId] (locally and remotely).
  void _discardOtherUnfinished(String? keepId) {
    for (final s in _unfinishedSessions()) {
      if (s.id != keepId) _deleteSession(s.id);
    }
  }

  void _deleteSession(String id) {
    boxWorkoutSessions.delete(id);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('sessions')
        .doc(id)
        .delete()
        .catchError((e) => debugPrint('Error deleting session $id: $e'));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _pauseTimer();
      saveSnapshot();
    } else if (state == AppLifecycleState.resumed && _pageVisible) {
      _resumeTimer();
    }
  }

  // ── Visibility-driven timer ───────────────────────────────────────────────

  /// Called by the session page when it becomes visible.
  void onSessionPageShown() {
    _pageVisible = true;
    _resumeTimer();
  }

  /// Called by the session page when it is disposed (no longer displayed).
  void onSessionPageHidden() {
    _pageVisible = false;
    _pauseTimer();
    updateSession();
  }

  /// Stops counting. The elapsed time is kept in [elapsedSeconds].
  void _pauseTimer() {
    if (_timer != null) {
      _pausedAt = DateTime.now();
    }
    _timer?.cancel();
    _timer = null;
  }

  void _resumeTimer() {
    if (!isActive || _timer != null) return;
    if (_pausedAt != null) {
      final gap = DateTime.now().difference(_pausedAt!);
      if (gap >= _staleGapThreshold) {
        _forgottenGapSeconds += gap.inSeconds;
      }
      _pausedAt = null;
    }
    _startTimer();
  }

  // ── Snapshot persistence ──────────────────────────────────────────────────

  /// Saves the current in-progress session state so it can be restored later.
  Future<void> saveSnapshot() async {
    final session = activeSession.value;
    if (session == null) return;
    await boxWorkoutSessions.put(session.id, session);
    await boxActiveSession.put(_snapshotKey, {
      'sessionId': session.id,
      'completedIndices': completedIndices.toList(),
      'elapsedSeconds': elapsedSeconds.value,
      'lastActiveAt': DateTime.now().toIso8601String(),
    });
  }

  /// Saves the in-progress session with its current elapsed time, locally
  /// (snapshot) and remotely. Called on page dispose and exercise toggle.
  Future<void> updateSession() async {
    final session = activeSession.value;
    if (session == null) return;
    await saveSnapshot();
    await _syncSessionToRemote(session, status: 'in_progress');
  }

  Future<void> _clearSnapshot() async {
    await boxActiveSession.delete(_snapshotKey);
  }

  /// At app start (Home), alert the user if there's an active session.
  void promptRestoreIfNeeded(BuildContext context) {
    if (_restorePromptShown || isActive) return;
    _restorePromptShown = true;
    final session = pendingSession.value;
    if (session == null) {
      _clearSnapshot();
      return;
    }
    _showActiveSessionDialog(
      context,
      session,
      title: 'session_restore_title'.tr,
      body: 'session_restore_body'.trParams({'name': session.routineName}),
      allowDiscard: true,
    );
  }

  void _showActiveSessionDialog(
    BuildContext context,
    WorkoutSession session, {
    required String title,
    required String body,
    required bool allowDiscard,
  }) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Theme.of(dialogCtx).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        title: Row(
          children: [
            Icon(Icons.timer_outlined, color: AppColors.accentText(dialogCtx)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ).subtitle1(color: AppColors.textPrimary(dialogCtx)),
            ),
          ],
        ),
        content: Text(body).body2(color: AppColors.textMuted(dialogCtx)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              if (allowDiscard) {
                _deleteSession(session.id);
                _discardOtherUnfinished(null);
                _clearSnapshot();
              }
            },
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Text(
              allowDiscard
                  ? 'session_restore_discard'.tr
                  : 'session_cancel'.tr,
            ).body2Bold(
              color: allowDiscard
                  ? AppColors.error100
                  : AppColors.textMuted(dialogCtx),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              resumePendingSession(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary100,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text('session_restore_resume'.tr)
                .body2Bold(color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// Opens the pending session (in memory or restored from storage).
  void resumePendingSession(BuildContext context) {
    if (isActive) {
      context.push(Routes.sessionPage);
      return;
    }
    final session = pendingSession.value;
    if (session == null) return;

    final raw = boxActiveSession.get(_snapshotKey);
    final matches = raw is Map && raw['sessionId'] == session.id;
    final completed = matches
        ? (raw['completedIndices'] as List? ?? []).cast<int>()
        : <int>[];
    final savedElapsed = matches
        ? (raw['elapsedSeconds'] as num? ?? 0).toInt()
        : DateTime.now().difference(session.startedAt).inSeconds;
    final lastActiveRaw = matches ? raw['lastActiveAt'] as String? : null;
    final lastActiveAt =
        lastActiveRaw != null ? DateTime.tryParse(lastActiveRaw) : null;
    final isStaleGap = lastActiveAt != null &&
        DateTime.now().difference(lastActiveAt) >= _staleGapThreshold;

    final totalSinceStart = DateTime.now().difference(session.startedAt).inSeconds;
    _forgottenGapSeconds =
        isStaleGap ? (totalSinceStart - savedElapsed).clamp(0, totalSinceStart) : 0;
    _pausedAt = null;
    final elapsed = isStaleGap ? savedElapsed : totalSinceStart;

    _discardOtherUnfinished(session.id);

    activeSession.value = session;
    completedIndices
      ..clear()
      ..addAll(completed.where((i) => i < session.exercises.length));
    elapsedSeconds.value = elapsed;
    saveSnapshot(); // timer starts when the session page is shown
    context.push(Routes.sessionPage);
  }

  void _syncElapsedFromStart() {
    final session = activeSession.value;
    if (session == null) return;
    final diff =
        DateTime.now().difference(session.startedAt).inSeconds - _forgottenGapSeconds;
    elapsedSeconds.value = diff < 0 ? 0 : diff;
  }

  void _startTimer() {
    _timer?.cancel();
    _syncElapsedFromStart();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _syncElapsedFromStart();
    });
  }

  // ── Getters ───────────────────────────────────────────────────────────────

  bool get isActive => activeSession.value != null;

  String get elapsedFormatted {
    final m = (elapsedSeconds.value ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSeconds.value % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int get totalExercises => activeSession.value?.exercises.length ?? 0;
  int get completedCount => completedIndices.length;

  double get progress =>
      totalExercises == 0 ? 0 : completedCount / totalExercises;

  // ── Confirmation modal ──────────────────────────────────────────────────

  void showStartConfirmation(BuildContext context, Routine routine) {
    // Only one session may be active at a time.
    final pending = pendingSession.value;
    if (pending != null) {
      _showActiveSessionDialog(
        context,
        pending,
        title: 'session_active_block_title'.tr,
        body: 'session_active_block_body'
            .trParams({'name': pending.routineName}),
        allowDiscard: false,
      );
      return;
    }
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (_) => _StartConfirmationDialog(routine: routine),
    );
  }

  // ── Session lifecycle ─────────────────────────────────────────────────────

  void startSession(BuildContext context, Routine routine) async {
    // Capture the router before closing the dialog / awaiting: the dialog's
    // context is disposed once it is popped.
    final router = GoRouter.of(context);
    Navigator.of(context, rootNavigator: true).pop(); // close dialog

    // Only one session may be in progress at a time.
    if (pendingSession.value != null) {
      showStartConfirmation(context, routine); // shows the "active" dialog
      return;
    }

    final cloned = routine.exercises
        .map((e) => Exercise(
            name: e.name,
            sets: e.sets,
            reps: e.reps,
            kg: e.kg,
            bisetWith: e.bisetWith))
        .toList();

    final session = WorkoutSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      routineId: routine.id,
      routineName: routine.name,
      startedAt: DateTime.now(),
      exercises: cloned,
    );

    await boxWorkoutSessions.put(session.id, session);

    activeSession.value = session;
    completedIndices.clear();
    elapsedSeconds.value = 0;

    saveSnapshot(); // timer starts when the session page is shown

    // 2. Sync user progress to Firestore when starting a session
    if (Get.isRegistered<ProgressController>()) {
      ProgressController.to.syncProgressToFirestore();
    }

    router.push(Routes.sessionPage);
  }

  /// Returns the indices that belong to the same biset group as [index]
  /// (just [index] itself when it isn't part of a biset). Links are followed
  /// in both directions, so chained/reversed links still form one group.
  List<int> groupOf(int index) {
    final exercises = activeSession.value?.exercises ?? const <Exercise>[];
    if (index < 0 || index >= exercises.length) return [index];

    final adjacency = <int, Set<int>>{};
    for (var i = 0; i < exercises.length; i++) {
      final p = exercises[i].bisetWith;
      if (p == null || p == i || p < 0 || p >= exercises.length) continue;
      adjacency.putIfAbsent(i, () => {}).add(p);
      adjacency.putIfAbsent(p, () => {}).add(i);
    }

    final group = <int>{index};
    final queue = [index];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      for (final n in adjacency[current] ?? const <int>{}) {
        if (group.add(n)) queue.add(n);
      }
    }
    return group.toList()..sort();
  }

  void toggleExercise(int index) {
    final group = groupOf(index);
    if (completedIndices.contains(index)) {
      completedIndices.removeAll(group);
    } else {
      completedIndices.addAll(group);
    }
    updateSession();
  }

  /// Shows the finish confirmation dialog.
  void showFinishConfirmation(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Theme.of(dialogCtx).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        title: Text(
          'session_finish_title'.tr,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ).subtitle1(color: AppColors.textPrimary(dialogCtx)),
        content: Text('session_finish_body'.tr)
            .body2(color: AppColors.textMuted(dialogCtx)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Text('session_cancel'.tr)
                .body2Bold(color: AppColors.textMuted(dialogCtx)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              finishSession(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary100,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child:
                Text('session_confirm'.tr).body2Bold(color: Colors.white),
          ),
        ],
      ),
    );
  }

  /// Discards immediately if no exercises are checked, otherwise asks confirmation.
  void showDiscardConfirmation(BuildContext context) {
    if (completedCount == 0) {
      cancelSession(context, showToast: true);
      return;
    }

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: Theme.of(dialogCtx).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        title: Text(
          'session_discard_title'.tr,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ).subtitle1(color: AppColors.textPrimary(dialogCtx)),
        content: Text('session_discard_body'.tr)
            .body2(color: AppColors.textMuted(dialogCtx)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Text('session_cancel'.tr)
                .body2Bold(color: AppColors.textMuted(dialogCtx)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              cancelSession(context, showToast: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error100,
              foregroundColor: Colors.white,
              elevation: 0,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child:
                Text('session_discard'.tr).body2Bold(color: Colors.white),
          ),
        ],
      ),
    );
  }

  void finishSession(BuildContext context) async {
    final router = GoRouter.of(context); // capture before any await
    _timer?.cancel();
    _timer = null;

    final session = activeSession.value;
    if (session != null) {
      session.finishedAt = DateTime.now();
      await boxWorkoutSessions.put(session.id, session);

      // 1. Sync completed session to Firestore
      _syncSessionToRemote(session, status: 'completed');

      // 2. Save each exercise in the completed session as a Workout log
      for (var i = 0; i < session.exercises.length; i++) {
        final exercise = session.exercises[i];
        if (exercise.name.isNotEmpty) {
          final workout = Workout(
            id: '${session.id}_$i',
            exerciseName: exercise.name,
            sets: exercise.sets,
            reps: exercise.reps,
            weightKg: exercise.kg,
            date: session.finishedAt ?? DateTime.now(),
          );
          try {
            if (Get.isRegistered<AddWorkout>()) {
              await Get.find<AddWorkout>().call(AddWorkoutParams(workout: workout));
            }
          } catch (e) {
            debugPrint('Error saving workout to Firestore on finish session: $e');
          }
        }
      }

      // 3. Sync updated progress stats to Firestore
      if (Get.isRegistered<ProgressController>()) {
        ProgressController.to.syncProgressToFirestore();
      }
    }

    activeSession.value = null;
    completedIndices.clear();
    elapsedSeconds.value = 0;
    _clearSnapshot();

    if (router.canPop()) router.pop();
  }

  Future<void> _syncSessionToRemote(WorkoutSession session, {required String status}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final doc = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('sessions')
          .doc(session.id);

      await doc.set({
        'id': session.id,
        'routineId': session.routineId,
        'routineName': session.routineName,
        'startedAt': session.startedAt.toIso8601String(),
        'finishedAt': session.finishedAt?.toIso8601String(),
        'status': status,
        'completedIndices': completedIndices.toList(),
        'elapsedSeconds': elapsedSeconds.value,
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
      }, SetOptions(merge: true));
      debugPrint('Workout session $status synced to Firestore: ${session.id}');
    } catch (e) {
      debugPrint('Error syncing workout session $status to Firestore: $e');
    }
  }

  void cancelSession(BuildContext context, {bool showToast = false}) {
    _timer?.cancel();
    _timer = null;

    final session = activeSession.value;
    if (session != null) {
      // Remove it locally and remotely since it's discarded
      _deleteSession(session.id);
    }

    activeSession.value = null;
    completedIndices.clear();
    elapsedSeconds.value = 0;
    _clearSnapshot();

    final messenger = ScaffoldMessenger.maybeOf(context);
    final toastBg = AppColors.surfaceElevated(context);
    final toastTextColor = AppColors.textPrimary(context);
    final toastBorder = AppColors.hairline(context);

    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.workoutsPage);
    }

    if (showToast && messenger != null) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 3),
          backgroundColor: toastBg,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: toastBorder),
          ),
          content: Text('session_discarded_toast'.tr)
              .body2(color: toastTextColor),
        ),
      );
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.onClose();
  }
}

// ─── Start confirmation dialog ────────────────────────────────────────────────

class _StartConfirmationDialog extends StatelessWidget {
  const _StartConfirmationDialog({required this.routine});

  final Routine routine;

  @override
  Widget build(BuildContext context) {
    final ctrl = SessionController.to;
    final count = routine.exercises.length;

    return Dialog(
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Routine icon avatar (concentric r=14 inside outer 24)
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.primaryGradientStart,
                    AppColors.primary100,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                routine.icon,
                style: const TextStyle(fontSize: 28),
              ),
            ),
            const SizedBox(height: 20),
            // Title
            Text(
              'session_start_title'.trParams({'name': routine.name}),
            ).headline(color: AppColors.textPrimary(context)),
            const SizedBox(height: 10),
            // Body
            Text(
              'session_start_body'.trParams({'count': '$count'}),
            ).body2(color: AppColors.textMuted(context), tabular: true),
            const SizedBox(height: 20),
            // Timer note pill
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.hairline(context)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    color: AppColors.accentText(context),
                    size: 16,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('session_timer_note'.tr).captionBold(
                      color: AppColors.accentText(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Action buttons (>= 48dp touch targets)
            Row(
              children: [
                // Cancel
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surfaceElevated(context),
                      foregroundColor: AppColors.textPrimary(context),
                      side: BorderSide(color: AppColors.hairline(context)),
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text('session_cancel'.tr).body2Bold(
                      color: AppColors.textPrimary(context),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Start session (single Von Restorff accent fill)
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => ctrl.startSession(context, routine),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary100,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text('session_start_btn'.tr).body2Bold(
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
