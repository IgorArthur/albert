import 'package:albert/features/coach/domain/services/coach_suggest_service.dart';
import 'package:albert/features/coach/presentation/controllers/coach_controller.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:flutter_test/flutter_test.dart';

Routine _routine(String id, String name, List<Exercise> exercises) => Routine(
      id: id,
      name: name,
      icon: '🏋️',
      createdAt: DateTime(2026, 1, 1),
      exercises: exercises,
    );

void main() {
  final push = _routine('r1', 'Push A', [
    Exercise(name: 'Barbell Bench Press', sets: 4, reps: 8, kg: 60),
    Exercise(name: 'Lateral Raise', sets: 3, reps: 12, kg: 10),
  ]);
  final pull = _routine('r2', 'Pull B', [
    Exercise(name: 'Chest-Supported Row', sets: 4, reps: 10, kg: 40),
  ]);
  final legs = _routine('r3', 'Legs C', [
    Exercise(name: 'Leg Press 45', sets: 4, reps: 10, kg: 120),
  ]);

  group('CoachSuggestService.availableOptions', () {
    test('hides library review when user has 0 routines', () {
      final opts = CoachSuggestService.availableOptions(hasRoutines: false);
      expect(opts, [
        CoachSuggestOption.nextWorkout,
        CoachSuggestOption.adaptPainOrEquipment,
        CoachSuggestOption.warmUp,
      ]);
    });

    test('includes the 4 core options when user has routines', () {
      final opts = CoachSuggestService.availableOptions(hasRoutines: true);
      expect(opts, [
        CoachSuggestOption.nextWorkout,
        CoachSuggestOption.reviewLibrary,
        CoachSuggestOption.adaptPainOrEquipment,
        CoachSuggestOption.warmUp,
      ]);
    });
  });

  group('CoachSuggestService.pickNextDueRoutine', () {
    test('advances rotation after most recently finished session', () {
      final sessions = [
        WorkoutSession(
          id: 's1',
          routineId: 'r1',
          routineName: 'Push A',
          startedAt: DateTime(2026, 12, 17, 10),
          finishedAt: DateTime(2026, 12, 17, 11),
          exercises: push.exercises,
        ),
      ];
      final next = CoachSuggestService.pickNextDueRoutine(
        [push, pull, legs],
        sessions,
      );
      expect(next?.id, 'r2');
    });

    test('wraps around from last routine back to first', () {
      final sessions = [
        WorkoutSession(
          id: 's2',
          routineId: 'r3',
          routineName: 'Legs C',
          startedAt: DateTime(2026, 12, 18, 10),
          finishedAt: DateTime(2026, 12, 18, 11),
          exercises: legs.exercises,
        ),
      ];
      final next = CoachSuggestService.pickNextDueRoutine(
        [push, pull, legs],
        sessions,
      );
      expect(next?.id, 'r1');
    });
  });

  group('CoachSuggestService.buildZeroTokenWarmUp', () {
    test('computes feeder sets at ~45% and ~65% of first compound lift', () {
      final wu = CoachSuggestService.buildZeroTokenWarmUp(
        nextRoutine: push,
        isPt: false,
      );
      expect(wu.userMessage, contains('Push A'));
      expect(wu.coachReply, startsWith('🔥 Coach suggestion:'));
      expect(wu.coachReply, contains('Barbell Bench Press'));
      // 60kg * 0.45 = 27kg, 60kg * 0.65 = 39kg
      expect(wu.coachReply, contains('27 kg'));
      expect(wu.coachReply, contains('39 kg'));
      // Real-life coach prose: no markdown bold, bullets, or numbered lists
      expect(wu.coachReply, isNot(contains('**')));
      expect(wu.coachReply, isNot(contains('•')));
      expect(wu.coachReply, isNot(contains('1. ')));
    });

    test('formats Portuguese warm-up when isPt is true', () {
      final wu = CoachSuggestService.buildZeroTokenWarmUp(
        nextRoutine: legs,
        isPt: true,
      );
      expect(wu.coachReply, startsWith('🔥 Sugestão do Coach:'));
      expect(wu.coachReply, contains('Tornozelo e quadril'));
      expect(wu.coachReply, isNot(contains('**')));
      expect(wu.coachReply, isNot(contains('•')));
      expect(wu.coachReply, isNot(contains('1. ')));
    });
  });

  group('CoachSuggestService.buildSuggestPrompt', () {
    test('nextWorkout with empty library requests starter routine_json', () {
      final built = CoachSuggestService.buildSuggestPrompt(
        option: CoachSuggestOption.nextWorkout,
        routines: const [],
        finishedSessions: const [],
        limitations: const [],
        isPt: false,
      );
      expect(built.userMessage, contains('starter workout'));
      expect(built.llmPrompt, contains('routine_json'));
    });

    test('reviewLibrary includes full exercise breakdown of all routines', () {
      final built = CoachSuggestService.buildSuggestPrompt(
        option: CoachSuggestOption.reviewLibrary,
        routines: [push, pull, legs],
        finishedSessions: const [],
        limitations: const [],
        isPt: false,
      );
      expect(built.llmPrompt, contains('Barbell Bench Press 4x8@60kg'));
      expect(built.llmPrompt, contains('Chest-Supported Row 4x10@40kg'));
      expect(built.llmPrompt, contains('Leg Press 45 4x10@120kg'));
    });

    test('adaptPainOrEquipment targets next due routine with recorded limits', () {
      final built = CoachSuggestService.buildSuggestPrompt(
        option: CoachSuggestOption.adaptPainOrEquipment,
        routines: [push],
        finishedSessions: const [],
        limitations: const ['Shoulder'],
        isPt: false,
      );
      expect(built.userMessage, contains('Shoulder'));
      expect(built.llmPrompt, contains('"targetName":"Push A"'));
    });

    test('reviewLibrary explicitly forbids JSON output', () {
      final built = CoachSuggestService.buildSuggestPrompt(
        option: CoachSuggestOption.reviewLibrary,
        routines: [push, pull, legs],
        finishedSessions: const [],
        limitations: const [],
        isPt: false,
      );
      expect(built.llmPrompt, contains('Do NOT output any JSON'));
    });
  });

  group('CoachController.extractSuggestedRoutine (JSON leak prevention)', () {
    test('strips ```json fence as well as ```routine_json', () {
      const raw = '''
🔥 Coach suggestion:
Your push day looks solid!

```json
{"action":"update","targetName":"Push A","name":"Push A","exercises":[{"name":"Incline DB Press","sets":3,"reps":10,"weight":20}]}
```''';
      final res = CoachController.extractSuggestedRoutine(raw);
      expect(res.cleanText, isNot(contains('```')));
      expect(res.cleanText, isNot(contains('"action"')));
      expect(res.routine?['name'], 'Push A');
    });

    test('strips JSON array of multiple routines without crashing', () {
      const raw = '''
🔥 Coach suggestion:
Here is a review of your split.

```routine_json
[
  {"action":"update","name":"Push A","exercises":[{"name":"Bench Press","sets":3,"reps":8,"weight":60}]},
  {"action":"update","name":"Pull B","exercises":[{"name":"Row","sets":3,"reps":10,"weight":40}]}
]
```''';
      final res = CoachController.extractSuggestedRoutine(raw);
      expect(res.cleanText, isNot(contains('[')));
      expect(res.cleanText, isNot(contains('"action"')));
      expect(res.routine?['name'], 'Push A');
    });

    test('strips truncated unclosed ```routine_json block and bare trailing JSON', () {
      const truncated =
          '🔥 Coach suggestion:\nGood balance!\n```routine_json\n{"action":"update","name":"Push';
      final res1 = CoachController.extractSuggestedRoutine(truncated);
      expect(res1.cleanText, '🔥 Coach suggestion:\nGood balance!');
      expect(res1.routine, isNull);

      const bare =
          '🔥 Coach suggestion:\nTry this routine.\n{"action":"create","name":"Core","exercises":[{"name":"Plank","sets":3,"reps":30,"weight":0}]}';
      final res2 = CoachController.extractSuggestedRoutine(bare);
      expect(res2.cleanText, '🔥 Coach suggestion:\nTry this routine.');
      expect(res2.routine?['name'], 'Core');
    });
  });
}
