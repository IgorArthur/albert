import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../workouts/data/hive/exercise.dart';
import '../../../workouts/data/hive/routine.dart';
import '../../../utils/hive/files/boxes.dart';
import '../../domain/entities/onboarding_profile.dart';

class OnboardingPlanGenerator {
  static const _cacheBoxName = 'onboardingPlanCache';

  Future<Box> _openCacheBox() async => Hive.isBoxOpen(_cacheBoxName)
      ? Hive.box(_cacheBoxName)
      : await Hive.openBox(_cacheBoxName);

  String _norm(String s) => s.trim().toLowerCase().replaceAll(' ', '_');

  String _cacheKey(OnboardingProfile p) =>
      '${_norm(p.goal)}|${_norm(p.sport ?? 'none')}|${_norm(p.experienceLevel)}|${p.daysPerWeek}|${_norm(p.place)}';

  Future<void> generateAndSave(OnboardingProfile profile) async {
    final isSignedIn = FirebaseAuth.instance.currentUser != null;
    final hasLimitations =
        profile.limitations.isNotEmpty || profile.limitationNote.isNotEmpty;
    final isSport = profile.goal == 'Sport preparation';

    if (!isSignedIn || (!hasLimitations && !isSport)) {
      final defaults = _buildDefaultRoutines(profile);
      for (final r in defaults) {
        await boxRoutines.put(r.id, r);
      }
      return;
    }

    final key = _cacheKey(profile);
    String? rawJson;
    if (!hasLimitations) {
      final box = await _openCacheBox();
      final cached = box.get(key);
      if (cached is String && cached.isNotEmpty) {
        rawJson = cached;
      }
    }

    if (rawJson == null) {
      try {
        final model = FirebaseAI.googleAI().generativeModel(
          model: 'gemini-3.5-flash-lite',
          generationConfig: GenerationConfig(
            maxOutputTokens: 700,
            temperature: 0.3,
          ),
        );
        final sportPart =
            profile.sport != null ? ' Sport: ${profile.sport}.' : '';
        final limPart = hasLimitations
            ? ' Limitations/injuries: ${profile.limitations.join(", ")} ${profile.limitationNote}.'
            : '';
        final prompt =
            'Create a ${profile.daysPerWeek}-day/week workout plan (${profile.sessionMinutes} min/session) '
            'for a ${profile.experienceLevel} athlete. Goal: ${profile.goal}.$sportPart '
            'Equipment: ${profile.place}.$limPart '
            'Return ONLY a JSON array of routines (max ${profile.daysPerWeek.clamp(1, 4)} routines), '
            'each with: {"name":"Routine Name","exercises":[{"name":"Exercise","sets":3,"reps":10,"weight":0}]}.';

        final res = await model.generateContent([Content.text(prompt)]);
        rawJson = (res.text ?? '')
            .replaceAll('```json', '')
            .replaceAll('```', '')
            .trim();

        if (!hasLimitations && rawJson.isNotEmpty) {
          final box = await _openCacheBox();
          await box.put(key, rawJson);
        }
      } catch (e) {
        debugPrint('OnboardingPlanGenerator error: $e');
        for (final r in _buildDefaultRoutines(profile)) {
          await boxRoutines.put(r.id, r);
        }
        return;
      }
    }

    try {
      final decoded = jsonDecode(rawJson) as List;
      final now = DateTime.now();
      for (var i = 0; i < decoded.length; i++) {
        final item = decoded[i];
        if (item is! Map) continue;
        final name = (item['name'] as String? ?? 'Workout ${i + 1}').trim();
        final rawEx = item['exercises'] as List? ?? const [];
        final exercises = rawEx.whereType<Map>().map((e) {
          return Exercise(
            name: (e['name'] as String? ?? 'Exercise').trim(),
            sets: (e['sets'] as num?)?.toInt() ?? 3,
            reps: (e['reps'] as num?)?.toInt() ?? 10,
            kg: (e['weight'] as num?)?.toDouble() ?? 0.0,
          );
        }).toList();
        if (exercises.isEmpty) continue;

        final routine = Routine(
          id: '${now.millisecondsSinceEpoch}_$i',
          name: name,
          exercises: exercises,
          icon: '🏋️',
          createdAt: now,
        );
        await boxRoutines.put(routine.id, routine);
      }
    } catch (e) {
      debugPrint('OnboardingPlanGenerator parse error: $e');
    }
  }

  List<Routine> _buildDefaultRoutines(OnboardingProfile p) {
    final now = DateTime.now();
    final sets = p.goal == 'Strength' ? 4 : 3;
    final reps = p.goal == 'Strength'
        ? 5
        : (p.goal == 'Gain muscle mass' ? 10 : 12);

    Exercise ex(String name) => Exercise(name: name, sets: sets, reps: reps, kg: 0);

    final isHome = p.place.startsWith('Home');
    final isBodyweight = p.place == 'Bodyweight';

    List<Exercise> push() => isBodyweight
        ? [ex('Push-Ups'), ex('Pike Push-Ups'), ex('Diamond Push-Ups'), ex('Plank')]
        : isHome
            ? [ex('Dumbbell Floor Press'), ex('Dumbbell Shoulder Press'), ex('Dumbbell Flyes'), ex('Tricep Overhead Extension')]
            : [ex('Bench Press'), ex('Overhead Press'), ex('Incline Dumbbell Press'), ex('Tricep Pushdown')];

    List<Exercise> pull() => isBodyweight
        ? [ex('Pull-Ups'), ex('Inverted Rows'), ex('Superman Hold'), ex('Hollow Body Hold')]
        : isHome
            ? [ex('Dumbbell Bent-Over Row'), ex('Single-Arm Dumbbell Row'), ex('Dumbbell Bicep Curl'), ex('Face Pulls (Band)')]
            : [ex('Lat Pulldown'), ex('Barbell Row'), ex('Face Pulls'), ex('Bicep Curls')];

    List<Exercise> legs() => isBodyweight
        ? [ex('Bodyweight Squats'), ex('Lunges'), ex('Glute Bridges'), ex('Calf Raises')]
        : isHome
            ? [ex('Goblet Squat'), ex('Dumbbell Romanian Deadlift'), ex('Bulgarian Split Squat'), ex('Calf Raises')]
            : [ex('Squat'), ex('Romanian Deadlift'), ex('Leg Press'), ex('Calf Raises')];

    List<({String name, List<Exercise> exercises})> plan;
    if (p.daysPerWeek <= 3) {
      plan = [
        (name: 'Full Body A', exercises: [push()[0], pull()[0], legs()[0], push()[1]]),
        (name: 'Full Body B', exercises: [legs()[1], push()[2], pull()[1], legs()[2]]),
        if (p.daysPerWeek == 3)
          (name: 'Full Body C', exercises: [push()[0], legs()[0], pull()[2], legs()[3]]),
      ];
    } else if (p.daysPerWeek == 4) {
      plan = [
        (name: 'Upper Body A', exercises: [push()[0], pull()[0], push()[1], pull()[2]]),
        (name: 'Lower Body A', exercises: [legs()[0], legs()[1], legs()[2], legs()[3]]),
        (name: 'Upper Body B', exercises: [push()[2], pull()[1], push()[3], pull()[3]]),
        (name: 'Lower Body B', exercises: [legs()[1], legs()[0], legs()[2], legs()[3]]),
      ];
    } else {
      plan = [
        (name: 'Push', exercises: push()),
        (name: 'Pull', exercises: pull()),
        (name: 'Legs', exercises: legs()),
      ];
    }

    return [
      for (var i = 0; i < plan.length; i++)
        Routine(
          id: '${now.millisecondsSinceEpoch}_$i',
          name: plan[i].name,
          exercises: plan[i].exercises,
          icon: '🏋️',
          createdAt: now,
        ),
    ];
  }
}
