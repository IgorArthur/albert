import 'package:albert/features/onboarding/data/datasources/onboarding_plan_generator.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const baseProfile = OnboardingProfile(
    goal: 'Gain muscle mass',
    experienceLevel: 'Intermediate',
    daysPerWeek: 3,
    sessionMinutes: 45,
    place: 'Full Gym',
  );

  group('OnboardingPlanGenerator.computeAge', () {
    test('computes exact age accounting for month and day', () {
      final now = DateTime(2026, 6, 15);
      expect(
        OnboardingPlanGenerator.computeAge(DateTime(2008, 6, 16), now: now),
        17,
      );
      expect(
        OnboardingPlanGenerator.computeAge(DateTime(2008, 6, 15), now: now),
        18,
      );
      expect(
        OnboardingPlanGenerator.computeAge(DateTime(1965, 1, 10), now: now),
        61,
      );
      expect(OnboardingPlanGenerator.computeAge(null, now: now), isNull);
    });
  });

  group('OnboardingPlanGenerator age-aware deterministic builder', () {
    final generator = OnboardingPlanGenerator();

    test('youth (<18) uses controlled motor-control rep ranges and avoids heavy axial barbell defaults', () {
      final routines = generator.buildDefaultRoutines(baseProfile, age: 15);
      expect(routines, isNotEmpty);
      final allExercises = routines.expand((r) => r.exercises).toList();
      final names = allExercises.map((e) => e.name).toList();
      expect(names, isNot(contains('Barbell Squat')));
      expect(names, isNot(contains('Barbell row')));
      expect(allExercises.first.sets, 3);
      expect(allExercises.first.reps, 12);
    });

    test('adult (18-59) uses standard split and hypertrophy volume', () {
      final routines = generator.buildDefaultRoutines(baseProfile, age: 30);
      expect(routines.length, 3);
      expect(routines.first.name, contains('Push'));
      expect(routines.first.exercises.first.sets, 4);
      expect(routines.first.exercises.first.reps, 10);
    });

    test('older adult (60+) uses joint-friendly Full Body routines with conservative volume', () {
      final routines = generator.buildDefaultRoutines(baseProfile, age: 65);
      expect(routines, isNotEmpty);
      for (final r in routines) {
        expect(r.name, contains('Full Body'));
        expect(r.exercises.length, lessThanOrEqualTo(4));
        expect(r.exercises.first.sets, 2);
        expect(r.exercises.first.reps, 10);
      }
    });
  });

  group('OnboardingPlanGenerator.buildGeminiPrompt', () {
    final generator = OnboardingPlanGenerator();

    test('includes computed age and bracket guidance in Gemini prompt', () async {
      final youthPrompt = await generator.buildGeminiPrompt(baseProfile, age: 16);
      expect(youthPrompt, contains('Age: 16 years.'));
      expect(youthPrompt, contains('Youth (<18)'));

      final olderPrompt = await generator.buildGeminiPrompt(baseProfile, age: 64);
      expect(olderPrompt, contains('Age: 64 years.'));
      expect(olderPrompt, contains('Older adult (60+)'));
    });
  });
}
