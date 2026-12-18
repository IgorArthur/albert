import 'package:albert/features/onboarding/data/datasources/onboarding_plan_generator.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final generator = OnboardingPlanGenerator();

  group('OnboardingPlanGenerator.buildDefaultRoutines (coach calibration)', () {
    test('2 days/wk uses Upper/Lower split (no Full Body default)', () {
      const profile = OnboardingProfile(
        goal: 'Gain muscle mass',
        experienceLevel: 'Beginner',
        daysPerWeek: 2,
        sessionMinutes: 45,
        place: 'Full Gym',
      );

      final routines = generator.buildDefaultRoutines(profile);

      expect(routines.length, 2);
      expect(routines.map((r) => r.name), [
        'A — Upper Body',
        'B — Lower Body',
      ]);
      for (final r in routines) {
        expect(r.exercises.length, inInclusiveRange(4, 6));
      }
    });

    test('3 days/wk beginner uses ABC (Push/Pull/Legs) with 4-6 exercises and 3x10 compounds', () {
      const profile = OnboardingProfile(
        goal: 'Gain muscle mass',
        experienceLevel: 'Beginner',
        daysPerWeek: 3,
        sessionMinutes: 45,
        place: 'Full Gym',
      );

      final routines = generator.buildDefaultRoutines(profile);

      expect(routines.length, 3);
      expect(routines.map((r) => r.name), [
        'A — Push',
        'B — Pull',
        'C — Legs',
      ]);
      for (final r in routines) {
        expect(r.exercises.length, inInclusiveRange(4, 6));
        // Compounds come first (3x10 for beginner hypertrophy)
        expect(r.exercises.first.sets, 3);
        expect(r.exercises.first.reps, 10);
      }
    });

    test('4 days/wk uses ABCD focused muscle-vector split with 4x10 compounds for intermediate', () {
      const profile = OnboardingProfile(
        goal: 'Gain muscle mass',
        experienceLevel: 'Intermediate',
        daysPerWeek: 4,
        sessionMinutes: 60,
        place: 'Full Gym',
      );

      final routines = generator.buildDefaultRoutines(profile);

      expect(routines.length, 4);
      expect(routines.map((r) => r.name), [
        'A — Chest & Triceps',
        'B — Back & Biceps',
        'C — Legs',
        'D — Shoulders & Core',
      ]);
      expect(routines.first.exercises.first.sets, 4);
      expect(routines.first.exercises.first.reps, 10);
      expect(routines.first.exercises.last.sets, 3);
    });

    test('5 days/wk Strength uses ABC (Push/Pull/Legs) with 4x5 compounds', () {
      const profile = OnboardingProfile(
        goal: 'Strength',
        experienceLevel: 'Advanced',
        daysPerWeek: 5,
        sessionMinutes: 60,
        place: 'Full Gym',
      );

      final routines = generator.buildDefaultRoutines(profile);

      expect(routines.length, 3);
      expect(routines.map((r) => r.name), [
        'A — Push',
        'B — Pull',
        'C — Legs',
      ]);
      expect(routines.first.exercises.first.sets, 4);
      expect(routines.first.exercises.first.reps, 5);
    });

    test('applies safe swaps for Knee, Lower back, and Shoulder limitations', () {
      const profile = OnboardingProfile(
        goal: 'General fitness',
        experienceLevel: 'Beginner',
        daysPerWeek: 3,
        sessionMinutes: 45,
        place: 'Full Gym',
        limitations: ['Knee', 'Lower back', 'Shoulder'],
      );

      final routines = generator.buildDefaultRoutines(profile);
      final allNames =
          routines.expand((r) => r.exercises.map((e) => e.name)).toList();

      expect(allNames, contains('Box Squat (Pain-Free ROM)'));
      expect(allNames, contains('Chest-Supported Machine Row'));
      expect(allNames, contains('Horizontal Leg Press 90°'));
      expect(allNames, contains('Neutral-Grip Dumbbell Bench Press'));
      expect(allNames, contains('Neutral-Grip Dumbbell Shoulder Press'));
      expect(allNames, isNot(contains('Barbell Squat')));
      expect(allNames, isNot(contains('Romanian Deadlift')));
      expect(allNames, isNot(contains('Barbell Row')));
      expect(allNames, isNot(contains('Overhead Press')));
    });
  });
}
