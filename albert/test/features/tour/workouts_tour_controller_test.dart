import 'dart:io';

import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/tour/presentation/controllers/workouts_tour_controller.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('albert_w_tour_ctrl_test_');
    Hive.init(tempDir.path);
    boxAuth = await Hive.openBox('boxAuth');
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    Get.reset();
    await boxAuth.clear();
  });

  tearDown(() {
    Get.reset();
  });

  test('persists completion independently from appTourCompleted/appTourPending', () {
    boxAuth.put('appTourCompleted', false);
    boxAuth.put('appTourPending', true);

    final controller = Get.put(WorkoutsTourController());
    expect(controller.hasCompletedTour, isFalse);

    controller.selectStepsForTest(isEmpty: true);
    controller.isActive.value = true;
    controller.complete();

    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isActive.value, isFalse);
    expect(boxAuth.get(WorkoutsTourController.completedKey), isTrue);
    expect(boxAuth.get('appTourCompleted'), isFalse);
    expect(boxAuth.get('appTourPending'), isTrue);
  });

  test('skip persists completion and leaves home tour keys untouched', () {
    boxAuth.put('appTourCompleted', false);
    boxAuth.put('appTourPending', true);

    final controller = Get.put(WorkoutsTourController());
    controller.selectStepsForTest(isEmpty: false);
    controller.isActive.value = true;
    controller.skip();

    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isActive.value, isFalse);
    expect(boxAuth.get('appTourCompleted'), isFalse);
    expect(boxAuth.get('appTourPending'), isTrue);
  });

  test('empty state configures 2 steps with header + emptyAddRoutine keys', () {
    final controller = Get.put(WorkoutsTourController());
    controller.selectStepsForTest(isEmpty: true);

    expect(controller.steps.length, 2);
    expect(controller.steps[0].key, controller.headerKey);
    expect(controller.steps[0].borderRadius, 16);
    expect(controller.steps[1].key, controller.emptyAddRoutineKey);
    expect(controller.steps[1].borderRadius, 30);

    // Previous clamps at 0
    controller.previous();
    expect(controller.currentStepIndex.value, 0);

    // Advance 0 -> 1 -> complete
    controller.isActive.value = true;
    controller.next();
    expect(controller.currentStepIndex.value, 1);
    controller.next();
    expect(controller.currentStepIndex.value, 1);
    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isActive.value, isFalse);
  });

  test('populated state configures 4 concentric steps with index-0 card keys', () {
    final controller = Get.put(WorkoutsTourController());
    controller.selectStepsForTest(isEmpty: false);

    expect(controller.steps.length, 4);
    expect(controller.steps[0].key, controller.firstRoutineEditKey);
    expect(controller.steps[0].borderRadius, 24);
    expect(controller.steps[1].key, controller.firstRoutineStartKey);
    expect(controller.steps[1].borderRadius, 24);
    expect(controller.steps[2].key, controller.firstRoutineDeleteKey);
    expect(controller.steps[2].isCircle, isTrue);
    expect(controller.steps[3].key, controller.addRoutineKey);
    expect(controller.steps[3].borderRadius, 20);

    controller.previous();
    expect(controller.currentStepIndex.value, 0);

    for (var expected = 1; expected < controller.steps.length; expected++) {
      controller.next();
      expect(controller.currentStepIndex.value, expected);
    }

    controller.previous();
    expect(controller.currentStepIndex.value, 2);
    controller.next();
    expect(controller.currentStepIndex.value, 3);

    controller.isActive.value = true;
    controller.next();
    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isActive.value, isFalse);
  });

  test('implements TourOverlayController contract alongside AppTourController', () {
    final home = Get.put(AppTourController());
    final workouts = Get.put(WorkoutsTourController());
    expect(home, isA<TourOverlayController>());
    expect(workouts, isA<TourOverlayController>());
  });
}
