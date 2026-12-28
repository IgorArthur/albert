import 'dart:io';
import 'package:albert/features/utils/getx/files/getx_controllers.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/data/models/workout_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:albert/main.dart';

void main() {
  Directory? tempDir;

  setUp(() async {
    Get.reset();
    tempDir = await Directory.systemTemp.createTemp('hive_test_');
    Hive.init(tempDir!.path);

    try {
      Hive.registerAdapter(ExerciseAdapter());
      Hive.registerAdapter(RoutineAdapter());
      Hive.registerAdapter(WorkoutSessionAdapter());
      Hive.registerAdapter(WorkoutModelAdapter());
    } catch (_) {}

    boxExercises = await Hive.openBox<Exercise>('exerciseBox');
    boxRoutines = await Hive.openBox<Routine>('routineBox');
    boxWorkoutSessions = await Hive.openBox<WorkoutSession>('workoutSessionBox');
    boxActiveSession = await Hive.openBox('activeSessionBox');
    boxAuth = await Hive.openBox('authBox');
    await boxAuth.put('user', {
      'uid': '123',
      'email': 'athlete@example.com',
      'displayName': 'Athlete',
      'photoURL': '',
    });
    await Hive.openBox<WorkoutModel>('workoutCacheBox');

    registerGetxControllers();
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir != null && await tempDir!.exists()) {
      await tempDir!.delete(recursive: true);
    }
  });

  testWidgets('App starts on Home page in Portuguese by default and can navigate to Workouts', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Verify that our home page is displayed in Portuguese (pt_BR default).
    expect(find.text('BEM-VINDO DE VOLTA'), findsOneWidget);

    // Tap on the Workouts tab (Treinos)
    expect(find.text('Treinos'), findsOneWidget);
    await tester.tap(find.text('Treinos'));
    await tester.pumpAndSettle();

    // Verify that we navigated to the Workouts page in Portuguese
    expect(find.text('Escolha uma rotina ou crie uma nova.'), findsOneWidget);
  });
}

