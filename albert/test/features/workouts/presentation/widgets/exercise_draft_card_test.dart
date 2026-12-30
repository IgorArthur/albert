import 'dart:io';

import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/widgets/exercise_draft_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('albert_draft_card_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(RoutineAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(ExerciseAdapter());
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(WorkoutSessionAdapter());
    }
    boxAuth = await Hive.openBox('boxAuth');
    boxRoutines = await Hive.openBox<Routine>('boxRoutines');
    boxWorkoutSessions = await Hive.openBox<WorkoutSession>('boxWorkoutSessions');
    boxActiveSession = await Hive.openBox('boxActiveSession');
    await ExerciseCatalog.ensureLoaded();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put(WorkoutsController());
  });

  tearDown(() {
    Get.reset();
  });

  Widget buildHarness({
    required Exercise exercise,
    required ThemeData theme,
    required Locale locale,
  }) {
    return GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: const Locale('en', 'US'),
      theme: theme,
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 800),
          textScaler: TextScaler.linear(1.3),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ExerciseDraftCard(index: 0, exercise: exercise),
          ),
        ),
      ),
    );
  }

  for (final locale in const [Locale('pt', 'BR'), Locale('en', 'US')]) {
    for (final entry in {
      'light': ThemeData.light(useMaterial3: true),
      'dark': ThemeData.dark(useMaterial3: true),
    }.entries) {
      testWidgets(
        'renders with zero overflow on 360x800 @ 1.3x (${locale.toLanguageTag()}, ${entry.key})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final exercise = Exercise(name: '', sets: 3, reps: 10, kg: 20);
          await tester.pumpWidget(
            buildHarness(
              exercise: exercise,
              theme: entry.value,
              locale: locale,
            ),
          );
          await tester.pumpAndSettle();

          // Open muscle group dropdown and select first canonical group.
          await tester.tap(find.byType(DropdownButtonFormField<String>).first);
          await tester.pumpAndSettle();
          final groupLabel = 'muscle_group_${kCanonicalMuscleGroups.first}'.tr;
          await tester.tap(find.text(groupLabel).last);
          await tester.pumpAndSettle();

          // Type a custom exercise query so both suggestions panel & custom row render.
          await tester.enterText(find.byType(TextField).first, 'Press custom');
          await tester.pumpAndSettle();

          // Select custom option so inline warning notice renders.
          await tester.tap(find.textContaining('Press custom').last);
          await tester.pumpAndSettle();

          expect(exercise.isCustom, isTrue);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('changing muscle group clears catalogId from a different group',
      (tester) async {
    final chestEntry = ExerciseCatalog.instance.search(
      muscleGroup: 'chest',
      query: '',
    ).first;
    final exercise = Exercise(
      name: chestEntry.localizedName(),
      sets: 4,
      reps: 8,
      kg: 60,
      catalogId: chestEntry.id,
      muscleGroup: 'chest',
    );

    await tester.pumpWidget(
      buildHarness(
        exercise: exercise,
        theme: ThemeData.dark(useMaterial3: true),
        locale: const Locale('en', 'US'),
      ),
    );
    await tester.pumpAndSettle();

    expect(exercise.catalogId, chestEntry.id);

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arms').last);
    await tester.pumpAndSettle();

    expect(exercise.muscleGroup, 'arms');
    expect(exercise.catalogId, isNull);
  });

  testWidgets('equipment dropdown saves selection and media button opens sheet',
      (tester) async {
    final exercise = Exercise(
      name: '',
      sets: 3,
      reps: 12,
      kg: 10,
      muscleGroup: 'chest',
    );

    await tester.pumpWidget(
      buildHarness(
        exercise: exercise,
        theme: ThemeData.dark(useMaterial3: true),
        locale: const Locale('pt', 'BR'),
      ),
    );
    await tester.pumpAndSettle();

    // Select optional equipment (Halter / Dumbbell)
    await tester.tap(find.byType(DropdownButtonFormField<String>).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Halter').last);
    await tester.pumpAndSettle();
    expect(exercise.equipment, 'dumbbell');

    // Open media demo placeholder sheet from first line button
    await tester.tap(find.byIcon(Icons.play_circle_outline_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Guia visual em breve'), findsOneWidget);
  });
}
