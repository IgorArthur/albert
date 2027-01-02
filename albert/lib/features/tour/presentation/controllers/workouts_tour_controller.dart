import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/tour/presentation/widgets/app_tour_overlay.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WorkoutsTourController extends GetxController
    implements TourOverlayController {
  static WorkoutsTourController get to => Get.find();

  static const completedKey = 'workoutsTourCompleted';

  // Empty-state target keys
  final headerKey = GlobalKey(debugLabel: 'workouts_tour_header');
  final emptyAddRoutineKey = GlobalKey(debugLabel: 'workouts_tour_empty_add');

  // Populated-state target keys (attached strictly to index == 0 + footer CTA)
  final firstRoutineEditKey = GlobalKey(debugLabel: 'workouts_tour_edit');
  final firstRoutineStartKey = GlobalKey(debugLabel: 'workouts_tour_start');
  final firstRoutineDeleteKey = GlobalKey(debugLabel: 'workouts_tour_delete');
  final addRoutineKey = GlobalKey(debugLabel: 'workouts_tour_add');

  late final List<AppTourStep> _emptySteps = [
    AppTourStep(
      key: headerKey,
      titleKey: 'workouts_tour_empty_header_title',
      bodyKey: 'workouts_tour_empty_header_body',
      padding: 6,
      borderRadius: 16,
    ),
    AppTourStep(
      key: emptyAddRoutineKey,
      titleKey: 'workouts_tour_empty_add_title',
      bodyKey: 'workouts_tour_empty_add_body',
      padding: 6,
      borderRadius: 30,
    ),
  ];

  late final List<AppTourStep> _populatedSteps = [
    AppTourStep(
      key: firstRoutineEditKey,
      titleKey: 'workouts_tour_edit_title',
      bodyKey: 'workouts_tour_edit_body',
      padding: 4,
      borderRadius: 24,
    ),
    AppTourStep(
      key: firstRoutineStartKey,
      titleKey: 'workouts_tour_start_title',
      bodyKey: 'workouts_tour_start_body',
      padding: 4,
      borderRadius: 24,
    ),
    AppTourStep(
      key: firstRoutineDeleteKey,
      titleKey: 'workouts_tour_delete_title',
      bodyKey: 'workouts_tour_delete_body',
      isCircle: true,
      padding: 4,
      borderRadius: 28,
    ),
    AppTourStep(
      key: addRoutineKey,
      titleKey: 'workouts_tour_add_title',
      bodyKey: 'workouts_tour_add_body',
      padding: 4,
      borderRadius: 20,
    ),
  ];

  List<AppTourStep> _activeSteps = const [];

  @override
  List<AppTourStep> get steps => _activeSteps;

  final isActive = false.obs;

  @override
  final currentStepIndex = 0.obs;

  OverlayEntry? _entry;

  bool get hasCompletedTour => boxAuth.get(completedKey) == true;

  bool get _isHomeTourActive =>
      Get.isRegistered<AppTourController>() &&
      AppTourController.to.isActive.value;

  void startIfEligible(
    BuildContext context, {
    required bool isEmpty,
  }) {
    if (hasCompletedTour || isActive.value || _isHomeTourActive) return;
    start(context, isEmpty: isEmpty);
  }

  void start(
    BuildContext context, {
    required bool isEmpty,
  }) {
    if (isActive.value) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _activeSteps = isEmpty ? _emptySteps : _populatedSteps;
    currentStepIndex.value = 0;
    isActive.value = true;
    _ensureCurrentStepVisible();

    _entry = OverlayEntry(
      builder: (_) => AppTourOverlay(controller: this),
    );
    overlay.insert(_entry!);
  }

  /// Selects the step list for unit tests without requiring an [Overlay].
  @visibleForTesting
  void selectStepsForTest({required bool isEmpty}) {
    _activeSteps = isEmpty ? _emptySteps : _populatedSteps;
    currentStepIndex.value = 0;
  }

  void _ensureCurrentStepVisible() {
    if (_activeSteps.isEmpty) return;
    final index = currentStepIndex.value;
    if (index < 0 || index >= _activeSteps.length) return;
    final targetCtx = _activeSteps[index].key.currentContext;
    if (targetCtx == null) return;
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(targetCtx) == true;
    try {
      Scrollable.ensureVisible(
        targetCtx,
        alignment: 0.25,
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
        curve: const Cubic(0.32, 0.72, 0.0, 1.0),
      );
    } catch (_) {}
  }

  @override
  void next() {
    if (_activeSteps.isEmpty) return;
    if (currentStepIndex.value < _activeSteps.length - 1) {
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
    boxAuth.put(completedKey, true);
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
