import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_cache_local_datasource.dart';
import 'package:albert/features/coach/data/datasources/coach_remote_datasource.dart';
import 'package:albert/features/coach/data/datasources/coach_usage_datasource.dart';
import 'package:albert/features/coach/domain/entities/coach_message.dart';
import 'package:albert/features/coach/domain/services/coach_suggest_service.dart';
import 'package:albert/features/coach/domain/usecases/ask_coach_question.dart';
import 'package:albert/features/coach/domain/usecases/evaluate_workout.dart';
import 'package:albert/features/coach/domain/usecases/get_workout_suggestion.dart';
import 'package:albert/features/coach/presentation/controllers/coach_controller.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetWorkoutSuggestion extends Mock implements GetWorkoutSuggestion {}

class _MockEvaluateWorkout extends Mock implements EvaluateWorkout {}

class _MockAskCoachQuestion extends Mock implements AskCoachQuestion {}

class _MockCoachRemoteDataSource extends Mock implements CoachRemoteDataSource {}

class _MockCoachUsageDataSource extends Mock implements CoachUsageDataSource {}

void main() {
  late Directory tempDir;
  late _MockGetWorkoutSuggestion mockSuggestion;
  late _MockEvaluateWorkout mockEvaluate;
  late _MockAskCoachQuestion mockAsk;
  late _MockCoachRemoteDataSource mockRemote;
  late _MockCoachUsageDataSource mockUsage;
  late CoachCacheLocalDataSource cacheDataSource;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('albert_warmup_zero_token');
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
    boxRoutines = await Hive.openBox<Routine>('testRoutineBox');
    boxWorkoutSessions =
        await Hive.openBox<WorkoutSession>('testWorkoutSessionBox');
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    await boxRoutines.clear();
    await boxWorkoutSessions.clear();
    mockSuggestion = _MockGetWorkoutSuggestion();
    mockEvaluate = _MockEvaluateWorkout();
    mockAsk = _MockAskCoachQuestion();
    mockRemote = _MockCoachRemoteDataSource();
    mockUsage = _MockCoachUsageDataSource();
    cacheDataSource = CoachCacheLocalDataSource();
    await cacheDataSource.clearAll();
  });

  test(
    'Warm-up suggestion makes 0 Gemini API calls, uses 0 tokens, and consumes 0 weekly quota',
    () async {
      final routine = Routine(
        id: 'r1',
        name: 'Upper Push',
        icon: '🔥',
        createdAt: DateTime(2026, 12, 19),
        exercises: [
          Exercise(name: 'Barbell Bench Press', sets: 4, reps: 8, kg: 80),
          Exercise(name: 'Lateral Raise', sets: 3, reps: 12, kg: 10),
        ],
      );
      await boxRoutines.put(routine.id, routine);

      final controller = CoachController(
        getWorkoutSuggestion: mockSuggestion,
        evaluateWorkoutUsecase: mockEvaluate,
        askCoachQuestion: mockAsk,
        remoteDataSource: mockRemote,
        usageDataSource: mockUsage,
        cacheDataSource: cacheDataSource,
      );

      await controller.runSuggestOption(CoachSuggestOption.warmUp);

      // 1. Verify ZERO interactions with any Gemini usecase, remote datasource, or quota limiter
      verifyZeroInteractions(mockAsk);
      verifyZeroInteractions(mockSuggestion);
      verifyZeroInteractions(mockEvaluate);
      verifyZeroInteractions(mockRemote);
      verifyZeroInteractions(mockUsage);

      // 2. Verify telemetry recorded 0 Gemini calls, 0 tokens, and 1 static (0-token) answer
      final metrics = await cacheDataSource.getMetrics();
      expect(metrics.geminiCalls, 0);
      expect(metrics.promptTokens, 0);
      expect(metrics.outputTokens, 0);
      expect(metrics.totalTokens, 0);
      expect(metrics.staticAnswers, 1);

      // 3. Verify user message + tailored coach reply (36kg & 52kg feeder sets for 80kg bench)
      expect(controller.messages.length, 2);
      expect(controller.messages.first.sender, MessageSender.user);
      expect(controller.messages.last.sender, MessageSender.coach);
      expect(controller.messages.last.text, contains('36 kg'));
      expect(controller.messages.last.text, contains('52 kg'));
    },
  );
}
