import 'dart:io';

import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('albert_tour_ctrl_test_');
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

  test('scheduleAfterOnboarding sets pending and clears completed', () {
    final controller = Get.put(AppTourController());
    expect(controller.isPendingAfterOnboarding, isFalse);
    expect(controller.hasCompletedTour, isFalse);

    controller.scheduleAfterOnboarding();
    expect(controller.isPendingAfterOnboarding, isTrue);
    expect(controller.hasCompletedTour, isFalse);
  });

  test('skip clears pending, marks completed, and deactivates tour', () {
    final controller = Get.put(AppTourController());
    controller.scheduleAfterOnboarding();
    controller.isActive.value = true;

    controller.skip();
    expect(controller.isPendingAfterOnboarding, isFalse);
    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isActive.value, isFalse);
  });

  test('complete clears pending, marks completed, and deactivates tour', () {
    final controller = Get.put(AppTourController());
    controller.scheduleAfterOnboarding();
    controller.isActive.value = true;

    controller.complete();
    expect(controller.isPendingAfterOnboarding, isFalse);
    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isActive.value, isFalse);
  });

  test('next and previous clamp cleanly across 0..4 and complete on final next', () {
    final controller = Get.put(AppTourController());
    expect(controller.steps.length, 5);
    expect(controller.currentStepIndex.value, 0);

    // Previous at 0 stays at 0
    controller.previous();
    expect(controller.currentStepIndex.value, 0);

    // Advance 0 -> 1 -> 2 -> 3 -> 4
    for (var expected = 1; expected < controller.steps.length; expected++) {
      controller.next();
      expect(controller.currentStepIndex.value, expected);
    }

    // Back 4 -> 3 -> 4
    controller.previous();
    expect(controller.currentStepIndex.value, 3);
    controller.next();
    expect(controller.currentStepIndex.value, 4);

    // Next on final step completes and persists
    controller.isActive.value = true;
    controller.next();
    expect(controller.currentStepIndex.value, 4);
    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isPendingAfterOnboarding, isFalse);
    expect(controller.isActive.value, isFalse);
  });
}
