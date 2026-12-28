import 'dart:io';

import 'package:albert/features/coach/domain/entities/coach_message.dart';
import 'package:albert/features/coach/domain/repositories/coach_repository.dart';
import 'package:albert/features/coach/domain/usecases/ask_coach_question.dart';
import 'package:albert/features/coach/domain/usecases/evaluate_workout.dart';
import 'package:albert/features/coach/domain/usecases/get_workout_suggestion.dart';
import 'package:albert/features/coach/presentation/controllers/coach_controller.dart';
import 'package:albert/features/coach/presentation/pages/coach_page.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _MockCoachRepo extends Mock implements CoachRepository {}

class _MockUserPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements UserPlatform {}

class _MockAuthPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements FirebaseAuthPlatform {}

class _FakeFirebaseApp extends Fake implements FirebaseApp {}

void main() {
  late _MockAuthPlatform mockAuth;
  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(_FakeFirebaseApp());
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();

    mockAuth = _MockAuthPlatform();
    when(() => mockAuth.delegateFor(app: any(named: 'app')))
        .thenReturn(mockAuth);
    when(
      () => mockAuth.setInitialValues(
        currentUser: any(named: 'currentUser'),
        languageCode: any(named: 'languageCode'),
      ),
    ).thenReturn(mockAuth);
    FirebaseAuthPlatform.instance = mockAuth;

    tempDir = await Directory.systemTemp.createTemp('coach_page_widget_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(ExerciseAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(RoutineAdapter());
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(WorkoutSessionAdapter());
    }
    boxExercises = await Hive.openBox<Exercise>('exerciseBox');
    boxRoutines = await Hive.openBox<Routine>('routineBox');
    boxWorkoutSessions =
        await Hive.openBox<WorkoutSession>('workoutSessionBox');
    boxActiveSession = await Hive.openBox('activeSessionBox');
    boxAuth = await Hive.openBox('authBox');
  });

  setUp(() async {
    Get.reset();
    await boxRoutines.clear();
    await boxWorkoutSessions.clear();
    if (Hive.isBoxOpen('coachChatBox')) {
      await Hive.box('coachChatBox').clear();
    }
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'CoachPage renders signed-in empty state, typing input, messages, and error banner without Obx or overflow errors',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final user = _MockUserPlatform();
      when(() => user.uid).thenReturn('uid-123');
      when(() => user.email).thenReturn('athlete@compasso.tech');
      when(() => user.isAnonymous).thenReturn(false);
      when(() => mockAuth.currentUser).thenReturn(user);
      when(() => mockAuth.authStateChanges())
          .thenAnswer((_) => Stream<UserPlatform?>.value(user));

      final repo = _MockCoachRepo();
      Get.put(WorkoutsController());
      final ctrl = Get.put(
        CoachController(
          getWorkoutSuggestion: GetWorkoutSuggestion(repo),
          evaluateWorkoutUsecase: EvaluateWorkout(repo),
          askCoachQuestion: AskCoachQuestion(repo),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: const CoachPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Typing in input toggles send button state cleanly
      await tester.enterText(find.byType(TextField), 'How much protein?');
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Populated messages + suggested routine button render cleanly
      ctrl.messages.addAll([
        CoachMessage(
          text: 'Build me a leg routine',
          sender: MessageSender.user,
          timestamp: DateTime.now(),
        ),
        CoachMessage(
          text: 'Here is a knee-safe leg session.',
          sender: MessageSender.coach,
          timestamp: DateTime.now(),
          suggestedRoutine: {
            'name': 'Legs A',
            'exercises': [
              {'name': 'Box Squat', 'sets': 3, 'reps': 10, 'weight': 40},
            ],
          },
        ),
      ]);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Here is a knee-safe leg session.'), findsOneWidget);

      // Friendly error banner renders without leaking raw exception text
      ctrl.errorMessage.value =
          'Coach AI error: SocketException: Failed host lookup';
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('No internet connection. Check your network and try again.'),
        findsOneWidget,
      );
    },
  );
}
