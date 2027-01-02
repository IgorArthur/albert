import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../widgets/app_tour_overlay.dart';

class AppTourStep {
  const AppTourStep({
    required this.key,
    required this.titleKey,
    required this.bodyKey,
    this.isCircle = false,
    this.padding = 6.0,
    this.borderRadius = 20.0,
  });

  final GlobalKey key;
  final String titleKey;
  final String bodyKey;
  final bool isCircle;
  final double padding;
  final double borderRadius;
}

abstract interface class TourOverlayController {
  List<AppTourStep> get steps;
  RxInt get currentStepIndex;
  void skip();
  void previous();
  void next();
}

class AppTourController extends GetxController
    implements TourOverlayController {
  static AppTourController get to => Get.find();

  static const _completedKey = 'appTourCompleted';
  static const _pendingKey = 'appTourPending';

  final startWorkoutKey = GlobalKey(debugLabel: 'tour_start_workout');
  final navWorkoutsKey = GlobalKey(debugLabel: 'tour_nav_workouts');
  final navCoachKey = GlobalKey(debugLabel: 'tour_nav_coach');
  final navProgressKey = GlobalKey(debugLabel: 'tour_nav_progress');
  final navProfileKey = GlobalKey(debugLabel: 'tour_nav_profile');

  @override
  late final List<AppTourStep> steps = [
    AppTourStep(
      key: startWorkoutKey,
      titleKey: 'tour_step_home_title',
      bodyKey: 'tour_step_home_body',
      padding: 6,
      borderRadius: 24,
    ),
    AppTourStep(
      key: navWorkoutsKey,
      titleKey: 'tour_step_workouts_title',
      bodyKey: 'tour_step_workouts_body',
      padding: 4,
      borderRadius: 16,
    ),
    AppTourStep(
      key: navCoachKey,
      titleKey: 'tour_step_coach_title',
      bodyKey: 'tour_step_coach_body',
      isCircle: true,
      padding: 6,
    ),
    AppTourStep(
      key: navProgressKey,
      titleKey: 'tour_step_progress_title',
      bodyKey: 'tour_step_progress_body',
      padding: 4,
      borderRadius: 16,
    ),
    AppTourStep(
      key: navProfileKey,
      titleKey: 'tour_step_profile_title',
      bodyKey: 'tour_step_profile_body',
      padding: 4,
      borderRadius: 16,
    ),
  ];

  final isActive = false.obs;
  @override
  final currentStepIndex = 0.obs;

  OverlayEntry? _entry;

  bool get hasCompletedTour => boxAuth.get(_completedKey) == true;
  bool get isPendingAfterOnboarding => boxAuth.get(_pendingKey) == true;

  void scheduleAfterOnboarding() {
    boxAuth.put(_pendingKey, true);
    boxAuth.put(_completedKey, false);
  }

  void startIfPending(BuildContext context) {
    if (!isPendingAfterOnboarding || isActive.value) return;
    boxAuth.put(_pendingKey, false);
    start(context);
  }

  void start(BuildContext context) {
    if (isActive.value) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    currentStepIndex.value = 0;
    isActive.value = true;
    _ensureCurrentStepVisible();

    _entry = OverlayEntry(
      builder: (_) => AppTourOverlay(controller: this),
    );
    overlay.insert(_entry!);
  }

  void _ensureCurrentStepVisible() {
    final targetCtx = steps[currentStepIndex.value].key.currentContext;
    if (targetCtx == null) return;
    try {
      Scrollable.ensureVisible(
        targetCtx,
        alignment: 0.25,
        duration: const Duration(milliseconds: 220),
        curve: const Cubic(0.32, 0.72, 0.0, 1.0),
      );
    } catch (_) {}
  }

  @override
  void next() {
    if (currentStepIndex.value < steps.length - 1) {
      currentStepIndex.value++;
      _ensureCurrentStepVisible();
    } else {
      complete();
    }
  }

  @override
  void previous() {
    if (currentStepIndex.value > 0) {
      currentStepIndex.value--;
      _ensureCurrentStepVisible();
    }
  }

  @override
  void skip() => _dismissAndPersist();

  void complete() => _dismissAndPersist();

  void _dismissAndPersist() {
    boxAuth.put(_completedKey, true);
    boxAuth.put(_pendingKey, false);
    _entry?.remove();
    _entry = null;
    isActive.value = false;
  }

  @override
  void onClose() {
    _entry?.remove();
    _entry = null;
    isActive.value = false;
    super.onClose();
  }
}
