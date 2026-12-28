import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../coach/data/datasources/coach_kb_datasource.dart';
import '../../../coach/domain/services/knowledge_retriever.dart';
import '../../../workouts/data/hive/exercise.dart';
import '../../../workouts/data/hive/routine.dart';
import '../../../workouts/presentation/getx/workouts_controller.dart';
import '../../../utils/firebase/files/resilient_app_check.dart';
import '../../../utils/hive/files/boxes.dart';
import '../../domain/entities/onboarding_profile.dart';

class OnboardingPlanGenerator {
  static const _cacheBoxName = 'onboardingPlanCache';
  static const _generatorVersion = 'v3';

  Future<Box> _openCacheBox() async => Hive.isBoxOpen(_cacheBoxName)
      ? Hive.box(_cacheBoxName)
      : await Hive.openBox(_cacheBoxName);

  String _norm(String s) => s.trim().toLowerCase().replaceAll(' ', '_');

  String _cacheKey(OnboardingProfile p) =>
      '$_generatorVersion|${_norm(p.goal)}|${_norm(p.sport ?? 'none')}|${_norm(p.experienceLevel)}|${p.daysPerWeek}|${_norm(p.place)}';

  Future<void> _saveRoutineLocalAndRemote(Routine r) async {
    await boxRoutines.put(r.id, r);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('routines')
          .doc(r.id)
          .set(routineToMap(r));
    } catch (e) {
      debugPrint('OnboardingPlanGenerator Firestore sync error: $e');
    }
  }

  Future<void> generateAndSave(OnboardingProfile profile) async {
    final isSignedIn = FirebaseAuth.instance.currentUser != null;
    final hasLimitations =
        profile.limitations.isNotEmpty || profile.limitationNote.isNotEmpty;
    final isSport = profile.goal == 'Sport preparation';

    if (!isSignedIn || (!hasLimitations && !isSport)) {
      final defaults = buildDefaultRoutines(profile);
      for (final r in defaults) {
        await _saveRoutineLocalAndRemote(r);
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
        final model = createAlbertFirebaseAI().generativeModel(
          model: 'gemini-3.5-flash-lite',
          generationConfig: GenerationConfig(
            maxOutputTokens: 800,
            temperature: 0.3,
          ),
        );
        final sportPart =
            profile.sport != null ? ' Sport: ${profile.sport}.' : '';
        final limPart = hasLimitations
            ? ' Limitations/injuries: ${profile.limitations.join(", ")} ${profile.limitationNote}. '
              'Apply safe swaps: Knee -> box/bench squat (pain-free ROM) & controlled-ROM leg press '
              '(avoid deep free squat/painful leg extension); Lower back -> chest-supported row, '
              'supported 45/90-deg leg press & core stability (avoid conventional deadlift & '
              'unsupported bent-over row); Shoulder -> neutral-grip presses & neutral-grip/machine '
              'lateral raises.'
            : '';
        final splitRule = profile.daysPerWeek == 2
            ? 'Use an Upper/Lower split (2 routines). Do NOT use Full Body.'
            : (profile.daysPerWeek == 3
                ? 'Use an ABC split (Push, Pull, Legs — 3 routines) so each muscle group gets focused individual work without full-body soreness. Do NOT use Full Body.'
                : (profile.daysPerWeek == 4
                    ? 'Prefer ABCD (4 routines) or rotating ABC (or Upper/Lower for hypertrophy).'
                    : 'Use rotating ABC (Push/Pull/Legs) or ABCD.'));
        final beginnerRule = profile.experienceLevel == 'Beginner'
            ? 'Beginner: prioritize motor control and light loads (weight: 0), moderate volume, no failure.'
            : '';

        var kbBlock = '';
        try {
          final kb = await CoachKbDataSource(enableRemote: false).loadFromAsset();
          final retriever = KnowledgeRetriever(kb);
          final cards = retriever.retrieve(
            'workout ${profile.goal} ${profile.sport ?? ''} '
            '${profile.limitations.join(' ')} ${profile.limitationNote}',
            context: RetrievalContext(
              sport: profile.sport,
              place: profile.place,
              limitations: profile.limitations,
            ),
            topK: 4,
          );
          kbBlock = retriever.formatPromptBlock(cards);
        } catch (_) {}

        final prompt =
            '${kbBlock.isNotEmpty ? '$kbBlock\n\n' : ''}'
            'Create a ${profile.daysPerWeek}-day/week workout plan (${profile.sessionMinutes} min/session) '
            'for a ${profile.experienceLevel} athlete. Goal: ${profile.goal}.$sportPart '
            'Equipment: ${profile.place}.$limPart '
            'Rules: $splitRule 4-6 exercises per routine; order 60-75% compound (multi-joint) '
            'exercises FIRST and 25-40% isolation/core exercises LAST. '
            'Sets x reps: Hypertrophy 3-4x8-12, Strength 3-5x4-6, Lose weight/General 3x12-15. '
            '$beginnerRule '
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
        for (final r in buildDefaultRoutines(profile)) {
          await _saveRoutineLocalAndRemote(r);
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
        await _saveRoutineLocalAndRemote(routine);
      }
    } catch (e) {
      debugPrint('OnboardingPlanGenerator parse error: $e');
    }
  }

  /// Zero-token deterministic builder calibrated to coach guidelines:
  /// - 4-6 exercises per session (5 default; 4 for 30-min sessions)
  /// - 60-75% compound (multi-joint) FIRST, 25-40% isolation/core LAST
  /// - Sets x Reps:
  ///   * Strength: 4x5 (Beginner: 3x5)
  ///   * Gain muscle mass: 3x10 (Intermediate/Advanced: 4x10 compounds, 3x12 isolations)
  ///   * Lose weight / General fitness: 3x12-15
  /// - Splits (per coach's standard practice — avoids Full Body default):
  ///   * 2 days/wk: Upper / Lower
  ///   * 3 days/wk: ABC (Push, Pull, Legs)
  ///   * 4 days/wk: ABCD focused split (Chest & Triceps, Back & Biceps, Legs, Shoulders & Core)
  ///   * 5-6 days/wk: ABC rotating (Push, Pull, Legs)
  /// - Safe swaps applied automatically if offline fallback runs with Knee/Lower back/Shoulder limits.
  List<Routine> buildDefaultRoutines(OnboardingProfile p) {
    final now = DateTime.now();
    final isBeginner = p.experienceLevel == 'Beginner';
    final isHome = p.place.startsWith('Home');
    final isBodyweight = p.place == 'Bodyweight';
    final maxExercises = p.sessionMinutes <= 30 ? 4 : 5;

    final lims = p.limitations.map((e) => e.toLowerCase()).toSet();
    final hasKnee = lims.contains('knee');
    final hasBack = lims.contains('lower back');
    final hasShoulder = lims.contains('shoulder');

    final int compoundSets;
    final int compoundReps;
    final int isoSets;
    final int isoReps;

    if (p.goal == 'Strength') {
      compoundSets = isBeginner ? 3 : 4;
      compoundReps = 5;
      isoSets = 3;
      isoReps = 8;
    } else if (p.goal == 'Gain muscle mass') {
      compoundSets = isBeginner ? 3 : 4;
      compoundReps = 10;
      isoSets = 3;
      isoReps = 12;
    } else {
      // Lose weight / General fitness / Sport fallback
      compoundSets = 3;
      compoundReps = 12;
      isoSets = 3;
      isoReps = 15;
    }

    Exercise comp(String name) =>
        Exercise(name: name, sets: compoundSets, reps: compoundReps, kg: 0);
    Exercise iso(String name) =>
        Exercise(name: name, sets: isoSets, reps: isoReps, kg: 0);

    // Safe-swap-aware movement library
    final squatPrimary = isBodyweight
        ? (hasKnee ? 'Box Bodyweight Squat' : 'Bodyweight Squats')
        : isHome
            ? (hasKnee ? 'Goblet Box Squat' : 'Goblet Squat')
            : (hasKnee
                ? 'Box Squat (Pain-Free ROM)'
                : (hasBack ? 'Leg Press 45° (Supported Back)' : 'Barbell Squat'));

    final legSecondary = isBodyweight
        ? (hasKnee ? 'Glute Bridges' : 'Reverse Lunges')
        : isHome
            ? (hasKnee ? 'Dumbbell Hip Thrust' : 'Bulgarian Split Squat')
            : (hasKnee
                ? 'Leg Press (Controlled ROM)'
                : 'Leg Press 45°');

    final hingePrimary = isBodyweight
        ? 'Single-Leg Glute Bridge'
        : isHome
            ? (hasBack ? 'Dumbbell Glute Bridge' : 'Dumbbell Romanian Deadlift')
            : (hasBack ? 'Horizontal Leg Press 90°' : 'Romanian Deadlift');

    final chestPrimary = isBodyweight
        ? 'Push-Ups'
        : isHome
            ? (hasShoulder
                ? 'Neutral-Grip Dumbbell Floor Press'
                : 'Dumbbell Floor Press')
            : (hasShoulder
                ? 'Neutral-Grip Dumbbell Bench Press'
                : 'Bench Press');

    final chestSecondary = isBodyweight
        ? 'Incline Push-Ups'
        : isHome
            ? 'Incline Dumbbell Press'
            : (hasShoulder
                ? 'Neutral-Grip Incline Dumbbell Press'
                : 'Incline Dumbbell Press');

    final shoulderCompound = isBodyweight
        ? (hasShoulder ? 'Incline Pike Push-Ups' : 'Pike Push-Ups')
        : isHome
            ? (hasShoulder
                ? 'Neutral-Grip Dumbbell Shoulder Press'
                : 'Dumbbell Shoulder Press')
            : (hasShoulder
                ? 'Neutral-Grip Dumbbell Shoulder Press'
                : 'Overhead Press');

    final rowPrimary = isBodyweight
        ? 'Inverted Rows'
        : isHome
            ? (hasBack
                ? 'Chest-Supported Dumbbell Row'
                : 'Single-Arm Dumbbell Row')
            : (hasBack ? 'Chest-Supported Machine Row' : 'Barbell Row');

    final verticalPull = isBodyweight
        ? 'Pull-Ups (or Assisted)'
        : isHome
            ? 'Band Lat Pulldown'
            : 'Lat Pulldown';

    final lateralIso = isBodyweight
        ? 'Plank Shoulder Taps'
        : isHome
            ? 'Neutral-Grip Lateral Raise'
            : (hasShoulder ? 'Neutral-Grip Lateral Raise' : 'Lateral Raises');

    final rearDeltIso = isBodyweight
        ? 'Prone Y-T-W Raises'
        : isHome
            ? 'Band Face Pulls'
            : 'Face Pulls';

    final tricepIso = isBodyweight
        ? 'Bench Dips (Controlled ROM)'
        : isHome
            ? 'Dumbbell Tricep Extension'
            : 'Cable Tricep Pushdown';

    final bicepIso = isBodyweight
        ? 'Chin-Up Hold / Isometric Curl'
        : isHome
            ? 'Dumbbell Bicep Curls'
            : 'Dumbbell Bicep Curls';

    final legIso = isBodyweight
        ? 'Calf Raises'
        : isHome
            ? 'Standing Dumbbell Calf Raises'
            : (hasKnee ? 'Seated Hamstring Curl' : 'Seated Leg Curl');

    final coreIso = 'Plank';

    List<Exercise> trimCount(List<Exercise> list) =>
        list.take(maxExercises).toList();

    List<({String name, List<Exercise> exercises})> plan;
    if (p.daysPerWeek <= 2) {
      // 2 days/wk: Upper / Lower basic split (compounds first, isolations last)
      plan = [
        (
          name: 'A — Upper Body',
          exercises: trimCount([
            comp(chestPrimary),
            comp(rowPrimary),
            comp(shoulderCompound),
            comp(verticalPull),
            iso(tricepIso),
          ]),
        ),
        (
          name: 'B — Lower Body',
          exercises: trimCount([
            comp(squatPrimary),
            comp(hingePrimary),
            comp(legSecondary),
            iso(legIso),
            iso(coreIso),
          ]),
        ),
      ];
    } else if (p.daysPerWeek == 4) {
      // 4 days/wk: ABCD focused muscle-vector split (compounds first, isolations last)
      plan = [
        (
          name: 'A — Chest & Triceps',
          exercises: trimCount([
            comp(chestPrimary),
            comp(chestSecondary),
            comp(isBodyweight ? 'Wide Push-Ups' : 'Machine / Dumbbell Chest Press'),
            iso(tricepIso),
            iso(coreIso),
          ]),
        ),
        (
          name: 'B — Back & Biceps',
          exercises: trimCount([
            comp(verticalPull),
            comp(rowPrimary),
            comp(isBodyweight
                ? 'Close-Grip Inverted Rows'
                : (isHome ? 'Two-Arm Band Row' : 'Seated Cable Row')),
            iso(rearDeltIso),
            iso(bicepIso),
          ]),
        ),
        (
          name: 'C — Legs',
          exercises: trimCount([
            comp(squatPrimary),
            comp(hingePrimary),
            comp(legSecondary),
            iso(legIso),
            iso('Calf Raises'),
          ]),
        ),
        (
          name: 'D — Shoulders & Core',
          exercises: trimCount([
            comp(shoulderCompound),
            comp(rowPrimary),
            iso(lateralIso),
            iso(rearDeltIso),
            iso(coreIso),
          ]),
        ),
      ];
    } else {
      // 3 days/wk OR 5-6 days/wk: ABC (Push / Pull / Legs) — individual muscle-group focus
      plan = [
        (
          name: 'A — Push',
          exercises: trimCount([
            comp(chestPrimary),
            comp(shoulderCompound),
            comp(chestSecondary),
            iso(lateralIso),
            iso(tricepIso),
          ]),
        ),
        (
          name: 'B — Pull',
          exercises: trimCount([
            comp(verticalPull),
            comp(rowPrimary),
            comp(isBodyweight
                ? 'Close-Grip Inverted Rows'
                : (isHome ? 'Two-Arm Band Row' : 'Seated Cable Row')),
            iso(rearDeltIso),
            iso(bicepIso),
          ]),
        ),
        (
          name: 'C — Legs',
          exercises: trimCount([
            comp(squatPrimary),
            comp(hingePrimary),
            comp(legSecondary),
            iso(legIso),
            iso('Calf Raises'),
          ]),
        ),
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
