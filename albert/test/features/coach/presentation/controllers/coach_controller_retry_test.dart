import 'dart:io';

import 'package:albert/core/error/failures.dart';
import 'package:albert/features/coach/domain/entities/coach_message.dart';
import 'package:albert/features/coach/domain/services/coach_suggest_service.dart';
import 'package:albert/features/coach/domain/usecases/ask_coach_question.dart';
import 'package:albert/features/coach/domain/usecases/evaluate_workout.dart';
import 'package:albert/features/coach/domain/usecases/get_workout_suggestion.dart';
import 'package:albert/features/coach/presentation/controllers/coach_controller.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'dart:ui' show Locale;
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetWorkoutSuggestion extends Mock implements GetWorkoutSuggestion {}

class _MockEvaluateWorkout extends Mock implements EvaluateWorkout {}

class _MockAskCoachQuestion extends Mock implements AskCoachQuestion {}

void main() {
  late Directory tempDir;
  late _MockGetWorkoutSuggestion mockSuggestion;
  late _MockEvaluateWorkout mockEvaluate;
  late _MockAskCoachQuestion mockAsk;

  setUpAll(() async {
    registerFallbackValue(
      const AskCoachQuestionParams(question: '', history: []),
    );
    tempDir = await Directory.systemTemp.createTemp('albert_coach_retry_test');
    Hive.init(tempDir.path);
    final exAdapter = ExerciseAdapter();
    final routineAdapter = RoutineAdapter();
    final sessionAdapter = WorkoutSessionAdapter();
    if (!Hive.isAdapterRegistered(exAdapter.typeId)) {
      Hive.registerAdapter(exAdapter);
    }
    if (!Hive.isAdapterRegistered(routineAdapter.typeId)) {
      Hive.registerAdapter(routineAdapter);
    }
    if (!Hive.isAdapterRegistered(sessionAdapter.typeId)) {
      Hive.registerAdapter(sessionAdapter);
    }
    boxRoutines = await Hive.openBox<Routine>('retryRoutineBox');
    boxWorkoutSessions =
        await Hive.openBox<WorkoutSession>('retryWorkoutSessionBox');
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    Get.reset();
    Get.testMode = true;
    Get.clearTranslations();
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en', 'US');

    await boxRoutines.clear();
    await boxWorkoutSessions.clear();
    if (Hive.isBoxOpen('coachChatBox')) {
      await Hive.box('coachChatBox').clear();
    }

    mockSuggestion = _MockGetWorkoutSuggestion();
    mockEvaluate = _MockEvaluateWorkout();
    mockAsk = _MockAskCoachQuestion();
  });

  tearDown(() {
    Get.reset();
  });

  test(
    'SocketException failure sets canRetryLastAction=true, sanitizes displayErrorMessage, and retryLastAction() retries without duplicating user bubble',
    () async {
      var callCount = 0;
      when(() => mockAsk(any())).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) {
          return const Left(
            ServerFailure('Coach AI error: SocketException: Failed host lookup'),
          );
        }
        return Right(
          CoachMessage(
            text: 'Aim for 10 to 16 hard sets per week split across 2 sessions.',
            sender: MessageSender.coach,
            timestamp: DateTime(2026, 12, 28, 12),
          ),
        );
      });

      final controller = CoachController(
        getWorkoutSuggestion: mockSuggestion,
        evaluateWorkoutUsecase: mockEvaluate,
        askCoachQuestion: mockAsk,
      );

      await controller.sendQuestion('How many weekly sets for chest?');

      // 1. Retry flag enabled and raw technical internals never exposed to UI
      expect(controller.canRetryLastAction, isTrue);
      final displayedError = controller.displayErrorMessage;
      expect(displayedError, isNotNull);
      expect(
        displayedError,
        'No internet connection. Check your network and try again.',
      );
      expect(displayedError, isNot(contains('SocketException')));
      expect(displayedError, isNot(contains('Coach AI error:')));
      expect(displayedError, isNot(contains('Failed host lookup')));

      // Only the initial user bubble is in the chat transcript
      expect(controller.messages.length, 1);
      expect(controller.messages.single.sender, MessageSender.user);
      expect(
        controller.messages.single.text,
        'How many weekly sets for chest?',
      );

      // 2. Retry action re-sends without duplicating the trailing user bubble
      await controller.retryLastAction();

      expect(callCount, 2);
      expect(controller.canRetryLastAction, isFalse);
      expect(controller.displayErrorMessage, isNull);

      final userMessages = controller.messages
          .where((m) => m.sender == MessageSender.user)
          .toList();
      expect(userMessages.length, 1);
      expect(controller.messages.length, 2);
      expect(controller.messages.first.sender, MessageSender.user);
      expect(controller.messages.last.sender, MessageSender.coach);
      expect(
        controller.messages.last.text,
        contains('10 to 16 hard sets'),
      );
    },
  );

  test(
    'Generic ServerFailure sanitizes technical internals and retryLastAction() works for suggest options without duplicating user bubble',
    () async {
      var callCount = 0;
      when(() => mockAsk(any())).thenAnswer((_) async {
        callCount++;
        if (callCount == 1) {
          return const Left(
            ServerFailure('Coach AI error: Internal exception 500'),
          );
        }
        return Right(
          CoachMessage(
            text: 'Today is a great day for your Upper Push session.',
            sender: MessageSender.coach,
            timestamp: DateTime(2026, 12, 28, 13),
          ),
        );
      });

      final controller = CoachController(
        getWorkoutSuggestion: mockSuggestion,
        evaluateWorkoutUsecase: mockEvaluate,
        askCoachQuestion: mockAsk,
      );

      await controller.runSuggestOption(CoachSuggestOption.nextWorkout);

      expect(controller.canRetryLastAction, isTrue);
      expect(
        controller.displayErrorMessage,
        'Coach Albert could not reply right now. Please try again.',
      );
      expect(controller.displayErrorMessage, isNot(contains('Coach AI error:')));
      expect(controller.messages.length, 1);
      expect(controller.messages.single.sender, MessageSender.user);

      await controller.retryLastAction();

      expect(callCount, 2);
      expect(controller.canRetryLastAction, isFalse);
      expect(controller.displayErrorMessage, isNull);
      expect(
        controller.messages.where((m) => m.sender == MessageSender.user).length,
        1,
      );
      expect(controller.messages.length, 2);
      expect(controller.messages.last.sender, MessageSender.coach);
    },
  );
}
