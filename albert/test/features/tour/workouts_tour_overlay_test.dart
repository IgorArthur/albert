import 'dart:io';

import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/tour/presentation/controllers/workouts_tour_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/pages/workouts_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

ThemeData _buildLightTheme() => ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      canvasColor: AppColors.lightBackground,
      cardColor: AppColors.lightCard,
      dividerColor: Colors.black.withValues(alpha: 0.08),
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary100,
        onPrimary: Colors.white,
        surface: AppColors.lightCard,
        onSurface: Color(0xFF171514),
        error: AppColors.error100,
      ),
    );

ThemeData _buildDarkTheme() => ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      cardColor: AppColors.surfaceCard,
      dividerColor: Colors.white.withValues(alpha: 0.08),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary100,
        onPrimary: Colors.white,
        surface: AppColors.surfaceCard,
        onSurface: Color(0xFFF5F3F0),
        error: AppColors.error100,
      ),
    );

Widget _buildWorkoutsHarness({
  ThemeMode themeMode = ThemeMode.dark,
  Locale locale = const Locale('en', 'US'),
  double textScale = 1.0,
}) {
  return GetMaterialApp(
    translations: AppTranslations(),
    locale: locale,
    fallbackLocale: const Locale('en', 'US'),
    theme: _buildLightTheme(),
    darkTheme: _buildDarkTheme(),
    themeMode: themeMode,
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      );
    },
    home: const WorkoutsPage(),
  );
}

Routine _sampleRoutine(String id, String name) => Routine(
      id: id,
      name: name,
      icon: '🔥',
      createdAt: DateTime(2027, 1, 1),
      exercises: [
        Exercise(name: 'Bench Press', sets: 3, reps: 10, kg: 60),
        Exercise(name: 'Incline Dumbbell Press', sets: 3, reps: 12, kg: 20),
      ],
    );

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('albert_w_tour_ovl_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ExerciseAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(RoutineAdapter());
    }
    boxAuth = await Hive.openBox('boxAuth');
    boxRoutines = await Hive.openBox('boxRoutines');
    boxWorkoutSessions = await Hive.openBox('boxWorkoutSessions');
    boxActiveSession = await Hive.openBox('boxActiveSession');
  });

  tearDownAll(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
    TextSizeManager.setSize(TextSize.normal);
    boxAuth.put(WorkoutsTourController.completedKey, false);
    boxAuth.put('appTourCompleted', false);
    boxAuth.put('appTourPending', false);
  });

  tearDown(() {
    TextSizeManager.setSize(TextSize.normal);
    Get.reset();
  });

  testWidgets('auto-triggers 2-step tour on empty library and persists on Got it',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(AppTourController());
    final workoutsTour = Get.put(WorkoutsTourController());
    Get.put(WorkoutsController());
    Get.put(SessionController());

    await tester.pumpWidget(_buildWorkoutsHarness());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(workoutsTour.isActive.value, isTrue);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Your workout library'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Create your first routine'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Got it'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(find.text('2 / 2'), findsNothing);
    expect(workoutsTour.isActive.value, isFalse);
    expect(workoutsTour.hasCompletedTour, isTrue);
  });

  testWidgets('does not auto-trigger when Home tour is active and does not mark completed',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final homeTour = Get.put(AppTourController());
    homeTour.isActive.value = true;
    final workoutsTour = Get.put(WorkoutsTourController());
    Get.put(WorkoutsController());
    Get.put(SessionController());

    await tester.pumpWidget(_buildWorkoutsHarness());
    await tester.pumpAndSettle();

    expect(workoutsTour.isActive.value, isFalse);
    expect(workoutsTour.hasCompletedTour, isFalse);
    expect(find.text('1 / 2'), findsNothing);
  });

  testWidgets('does not auto-trigger when already completed', (tester) async {
    boxAuth.put(WorkoutsTourController.completedKey, true);
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(AppTourController());
    final workoutsTour = Get.put(WorkoutsTourController());
    Get.put(WorkoutsController());
    Get.put(SessionController());

    await tester.pumpWidget(_buildWorkoutsHarness());
    await tester.pumpAndSettle();

    expect(workoutsTour.isActive.value, isFalse);
    expect(find.text('1 / 2'), findsNothing);
    expect(find.text('1 / 4'), findsNothing);
  });

  testWidgets('does not auto-trigger over pending edit routine sheet',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(AppTourController());
    final workoutsTour = Get.put(WorkoutsTourController());
    final workoutsController = Get.put(WorkoutsController());
    Get.put(SessionController());

    final routine = _sampleRoutine('r1', 'Push Day');
    workoutsController.routines.add(routine);
    workoutsController.setPendingEditRoutine(routine);

    await tester.pumpWidget(_buildWorkoutsHarness());
    await tester.pumpAndSettle();

    expect(workoutsTour.isActive.value, isFalse);
    expect(workoutsTour.hasCompletedTour, isFalse);
    expect(find.text('1 / 4'), findsNothing);
  });

  testWidgets('populated library with multiple routines runs 4 unique steps without GlobalKey collision',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(AppTourController());
    final workoutsTour = Get.put(WorkoutsTourController());
    final workoutsController = Get.put(WorkoutsController());
    Get.put(SessionController());

    workoutsController.routines.addAll([
      _sampleRoutine('r1', 'Push Day'),
      _sampleRoutine('r2', 'Pull Day'),
    ]);

    await tester.pumpWidget(_buildWorkoutsHarness());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(workoutsTour.isActive.value, isTrue);
    expect(find.text('1 / 4'), findsOneWidget);
    expect(find.text('Tap to edit'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('2 / 4'), findsOneWidget);
    expect(find.text('Start your session'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('3 / 4'), findsOneWidget);
    expect(find.text('Delete safely'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('4 / 4'), findsOneWidget);
    expect(find.text('Build a new routine'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(workoutsTour.isActive.value, isFalse);
    expect(workoutsTour.hasCompletedTour, isTrue);
  });

  testWidgets('falls back to centered tooltip when target disappears mid-tour',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(AppTourController());
    final workoutsTour = Get.put(WorkoutsTourController());
    final workoutsController = Get.put(WorkoutsController());
    Get.put(SessionController());

    workoutsController.routines.add(_sampleRoutine('r1', 'Push Day'));

    await tester.pumpWidget(_buildWorkoutsHarness());
    await tester.pumpAndSettle();
    expect(find.text('1 / 4'), findsOneWidget);

    // Mutate library to empty mid-tour so card GlobalKeys become unmounted
    workoutsController.routines.clear();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1 / 4'), findsOneWidget);
    expect(find.text('Tap to edit'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(workoutsTour.isActive.value, isFalse);
    expect(workoutsTour.hasCompletedTour, isTrue);
  });

  testWidgets('Back button steps backward and onClose cleans up active overlay',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(AppTourController());
    final workoutsTour = Get.put(WorkoutsTourController());
    Get.put(WorkoutsController());
    Get.put(SessionController());

    await tester.pumpWidget(_buildWorkoutsHarness());
    await tester.pumpAndSettle();

    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Back'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);

    // Disposing controller while active must remove OverlayEntry and clear isActive
    workoutsTour.onClose();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(workoutsTour.isActive.value, isFalse);
    expect(find.text('1 / 2'), findsNothing);
    expect(workoutsTour.hasCompletedTour, isFalse);
  });

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in [const Locale('en', 'US'), const Locale('pt', 'BR')]) {
      testWidgets(
        'renders populated tour cleanly in ${themeMode.name} (${locale.toLanguageTag()}) at 1.3x TextScaler on 360x800',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          Get.put(AppTourController());
          final workoutsTour = Get.put(WorkoutsTourController());
          final workoutsController = Get.put(WorkoutsController());
          Get.put(SessionController());

          workoutsController.routines.add(_sampleRoutine('r1', 'Upper Body A'));

          await tester.pumpWidget(
            _buildWorkoutsHarness(
              themeMode: themeMode,
              locale: locale,
              textScale: 1.3,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('1 / 4'), findsOneWidget);

          final nextLabel = locale.languageCode == 'pt' ? 'Próximo' : 'Next';
          for (var step = 2; step <= 4; step++) {
            await tester.tap(find.text(nextLabel));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('$step / 4'), findsOneWidget);
          }

          workoutsTour.complete();
          await tester.pumpAndSettle();
        },
      );
    }
  }
}
