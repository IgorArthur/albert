import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../coach/data/datasources/coach_kb_datasource.dart';
import '../../../coach/domain/services/knowledge_retriever.dart';
import '../../../profile/presentation/getx/profile_controller.dart';
import '../../../workouts/data/hive/exercise.dart';
import '../../../workouts/data/hive/routine.dart';
import '../../../workouts/domain/services/exercise_catalog.dart';
import '../../../workouts/presentation/getx/workouts_controller.dart';
import '../../../utils/firebase/files/resilient_app_check.dart';
import '../../../utils/hive/files/boxes.dart';
import '../../domain/entities/onboarding_profile.dart';

enum AgeBracket {
  youth,
  adult,
  olderAdult,
}

class OnboardingPlanGenerator {
  static const _cacheBoxName = 'onboardingPlanCache';
  static const _generatorVersion = 'v4';

  /// Computes exact chronological age in years from [birthdate] relative to [now].
  static int? computeAge(DateTime? birthdate, {DateTime? now}) {
    if (birthdate == null) return null;
    final today = (now ?? DateTime.now()).toLocal();
    final dob = birthdate.toLocal();
    int years = today.year - dob.year;
    if (today.month < dob.month ||
        (today.month == dob.month && today.day < dob.day)) {
      years--;
    }
    return years < 0 ? 0 : years;
  }

  static AgeBracket bracketForAge(int? age) {
    if (age == null) return AgeBracket.adult;
    if (age < 18) return AgeBracket.youth;
    if (age >= 60) return AgeBracket.olderAdult;
    return AgeBracket.adult;
  }

  int? _resolveAge({DateTime? birthdate, int? age}) {
    if (age != null) return age;
    if (birthdate != null) return computeAge(birthdate);
    if (Get.isRegistered<ProfileController>()) {
      return computeAge(ProfileController.to.dateOfBirth.value);
    }
    return null;
  }

  Future<Box> _openCacheBox() async => Hive.isBoxOpen(_cacheBoxName)
      ? Hive.box(_cacheBoxName)
      : await Hive.openBox(_cacheBoxName);

  String _norm(String s) => s.trim().toLowerCase().replaceAll(' ', '_');

  String _cacheKey(OnboardingProfile p, AgeBracket bracket) =>
      '$_generatorVersion|${bracket.name}|${_norm(p.goal)}|${_norm(p.sport ?? 'none')}|${_norm(p.experienceLevel)}|${p.daysPerWeek}|${_norm(p.place)}';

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

  Exercise _makeExercise({
    required String name,
    required int sets,
    required int reps,
    double kg = 0,
    String? catalogId,
    String? muscleGroup,
  }) {
    final matched = (catalogId != null
            ? ExerciseCatalog.instance.byId(catalogId)
            : null) ??
        ExerciseCatalog.instance.byExactName(name);
    return Exercise(
      name: name,
      sets: sets,
      reps: reps,
      kg: kg,
      catalogId: matched?.id ?? catalogId,
      muscleGroup: muscleGroup ?? matched?.muscleGroup,
      imageUrl: matched?.imageUrl,
      videoUrl: matched?.videoUrl,
      isCustom: false,
    );
  }

  Future<void> generateAndSave(
    OnboardingProfile profile, {
    DateTime? birthdate,
    int? age,
  }) async {
    final resolvedAge = _resolveAge(birthdate: birthdate, age: age);
    final bracket = bracketForAge(resolvedAge);
    final isSignedIn = FirebaseAuth.instance.currentUser != null;
    final hasLimitations =
        profile.limitations.isNotEmpty || profile.limitationNote.isNotEmpty;
    final isSport = profile.goal == 'Sport preparation';

    if (!isSignedIn || (!hasLimitations && !isSport)) {
      final defaults = buildDefaultRoutines(
        profile,
        birthdate: birthdate,
        age: resolvedAge,
      );
      for (final r in defaults) {
        await _saveRoutineLocalAndRemote(r);
      }
      return;
    }

    final key = _cacheKey(profile, bracket);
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
        final prompt = await buildGeminiPrompt(
          profile,
          age: resolvedAge,
        );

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
        for (final r in buildDefaultRoutines(
          profile,
          birthdate: birthdate,
          age: resolvedAge,
        )) {
          await _saveRoutineLocalAndRemote(r);
        }
        return;
      }
    }

    try {
      final decoded = jsonDecode(rawJson) as List;
      final now = DateTime.now();
      var savedAny = false;
      for (var i = 0; i < decoded.length; i++) {
        final item = decoded[i];
        if (item is! Map) continue;
        final name = (item['name'] as String? ?? 'Workout ${i + 1}').trim();
        final rawEx = item['exercises'] as List? ?? const [];
        final exercises = rawEx.whereType<Map>().map((e) {
          return _makeExercise(
            name: (e['name'] as String? ?? 'Exercise').trim(),
            sets: (e['sets'] as num?)?.toInt() ?? 3,
            reps: (e['reps'] as num?)?.toInt() ?? 10,
            kg: (e['weight'] as num?)?.toDouble() ?? 0.0,
            catalogId: e['catalogId'] as String?,
            muscleGroup: e['muscleGroup'] as String?,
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
        savedAny = true;
      }
      if (!savedAny) {
        for (final r in buildDefaultRoutines(
          profile,
          birthdate: birthdate,
          age: resolvedAge,
        )) {
          await _saveRoutineLocalAndRemote(r);
        }
      }
    } catch (e) {
      debugPrint('OnboardingPlanGenerator parse error: $e');
      for (final r in buildDefaultRoutines(
        profile,
        birthdate: birthdate,
        age: resolvedAge,
      )) {
        await _saveRoutineLocalAndRemote(r);
      }
    }
  }

  /// Builds the age-aware prompt for Gemini 3.5 Flash Lite (exposed for unit tests).
  Future<String> buildGeminiPrompt(
    OnboardingProfile profile, {
    DateTime? birthdate,
    int? age,
  }) async {
    final resolvedAge = _resolveAge(birthdate: birthdate, age: age);
    final bracket = bracketForAge(resolvedAge);
    final hasLimitations =
        profile.limitations.isNotEmpty || profile.limitationNote.isNotEmpty;
    final sportPart = profile.sport != null ? ' Sport: ${profile.sport}.' : '';
    final agePart = resolvedAge != null ? ' Age: $resolvedAge years.' : '';

    final ageRule = switch (bracket) {
      AgeBracket.youth =>
        'Youth (<18): prioritize motor control, technique mastery, light-to-moderate loads (weight: 0), '
            'controlled 10-15 rep ranges, and avoid maximal-load or heavy axial spinal loading.',
      AgeBracket.olderAdult =>
        'Older adult (60+): use joint-friendly Full Body / low-impact routines, conservative weekly set volume '
            '(2-3 sets per exercise), longer recovery emphasis, and avoid high-impact plyometrics or 1RM-style loading.',
      AgeBracket.adult => '',
    };

    final limPart = hasLimitations
        ? ' Limitations/injuries: ${profile.limitations.join(", ")} ${profile.limitationNote}. '
            'Apply safe swaps: Knee -> box/bench squat (pain-free ROM) & controlled-ROM leg press '
            '(avoid deep free squat/painful leg extension); Lower back -> chest-supported row, '
            'supported 45/90-deg leg press & core stability (avoid conventional deadlift & '
            'unsupported bent-over row); Shoulder -> neutral-grip presses & neutral-grip/machine '
            'lateral raises.'
        : '';

    final splitRule = bracket == AgeBracket.olderAdult
        ? 'Prefer joint-friendly Full Body routines with at least 48h recovery emphasis.'
        : (profile.daysPerWeek == 2
            ? 'Use an Upper/Lower split (2 routines). Do NOT use Full Body.'
            : (profile.daysPerWeek == 3
                ? 'Use an ABC split (Push, Pull, Legs — 3 routines) so each muscle group gets focused individual work without full-body soreness. Do NOT use Full Body.'
                : (profile.daysPerWeek == 4
                    ? 'Prefer ABCD (4 routines) or rotating ABC (or Upper/Lower for hypertrophy).'
                    : 'Use rotating ABC (Push/Pull/Legs) or ABCD.')));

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

    return '${kbBlock.isNotEmpty ? '$kbBlock\n\n' : ''}'
        'Create a ${profile.daysPerWeek}-day/week workout plan (${profile.sessionMinutes} min/session) '
        'for a ${profile.experienceLevel} athlete.$agePart Goal: ${profile.goal}.$sportPart '
        'Equipment: ${profile.place}.$limPart '
        'Rules: $splitRule 4-6 exercises per routine; order 60-75% compound (multi-joint) '
        'exercises FIRST and 25-40% isolation/core exercises LAST. '
        'Sets x reps: Hypertrophy 3-4x8-12, Strength 3-5x4-6, Lose weight/General 3x12-15. '
        '$ageRule $beginnerRule '
        'Return ONLY a JSON array of routines (max ${profile.daysPerWeek.clamp(1, 4)} routines), '
        'each with: {"name":"Routine Name","exercises":[{"name":"Exercise","sets":3,"reps":10,"weight":0}]}.';
  }

  /// Zero-token deterministic builder calibrated to coach guidelines & user age:
  /// - Youth (<18): light-to-moderate technique/motor-control loads, controlled reps, no heavy axial defaults
  /// - Adults (18-59): standard split & recovery tuning by Goal, Level, Schedule, Place, Limitations
  /// - Older adults (60+): joint-friendly Full Body / low-impact defaults, conservative set volume
  List<Routine> buildDefaultRoutines(
    OnboardingProfile p, {
    DateTime? birthdate,
    int? age,
  }) {
    final now = DateTime.now();
    final resolvedAge = _resolveAge(birthdate: birthdate, age: age);
    final bracket = bracketForAge(resolvedAge);

    final isBeginner = p.experienceLevel == 'Beginner';
    final isHome = p.place.startsWith('Home');
    final isBodyweight = p.place == 'Bodyweight';
    final maxExercises = bracket == AgeBracket.olderAdult
        ? 4
        : (p.sessionMinutes <= 30 ? 4 : 5);

    final lims = p.limitations.map((e) => e.toLowerCase()).toSet();
    final hasKnee = lims.contains('knee');
    final hasBack = lims.contains('lower back');
    final hasShoulder = lims.contains('shoulder');

    final int compoundSets;
    final int compoundReps;
    final int isoSets;
    final int isoReps;

    if (bracket == AgeBracket.youth) {
      // Youth (<18): motor control & technique, moderate controlled reps, conservative sets
      compoundSets = 3;
      compoundReps = 12;
      isoSets = 2;
      isoReps = 12;
    } else if (bracket == AgeBracket.olderAdult) {
      // Older adults (60+): conservative weekly volume, joint-friendly controlled reps
      compoundSets = 2;
      compoundReps = 10;
      isoSets = 2;
      isoReps = 12;
    } else if (p.goal == 'Strength') {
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

    Exercise comp(String name) => _makeExercise(
          name: name,
          sets: compoundSets,
          reps: compoundReps,
        );
    Exercise iso(String name) => _makeExercise(
          name: name,
          sets: isoSets,
          reps: isoReps,
        );

    final avoidHeavyAxial =
        bracket == AgeBracket.youth || bracket == AgeBracket.olderAdult;

    // Safe-swap-aware movement library
    final squatPrimary = isBodyweight
        ? (hasKnee ? 'Box Bodyweight Squat' : 'Bodyweight Squats')
        : isHome
            ? (hasKnee ? 'Goblet Box Squat' : 'Goblet Squat')
            : (hasKnee
                ? 'Box Squat (Pain-Free ROM)'
                : (hasBack || avoidHeavyAxial
                    ? 'Leg Press 45°'
                    : 'Barbell Squat'));

    final legSecondary = isBodyweight
        ? (hasKnee ? 'Glute bridge' : 'Reverse lunge')
        : isHome
            ? (hasKnee ? 'Dumbbell Hip Thrust' : 'Bulgarian split squat')
            : (hasKnee
                ? 'Leg Press (Controlled ROM)'
                : 'Leg Press 45°');

    final hingePrimary = isBodyweight
        ? 'Single-leg glute bridge'
        : isHome
            ? (hasBack || avoidHeavyAxial
                ? 'Glute bridge'
                : 'Dumbbell Romanian Deadlift')
            : (hasBack
                ? 'Horizontal Leg Press 90°'
                : (avoidHeavyAxial
                    ? 'Seated leg curl'
                    : 'Romanian deadlift'));

    final chestPrimary = isBodyweight
        ? 'Push-up'
        : isHome
            ? (hasShoulder
                ? 'Neutral-Grip Dumbbell Floor Press'
                : 'Dumbbell bench press')
            : (hasShoulder
                ? 'Neutral-Grip Dumbbell Bench Press'
                : (bracket == AgeBracket.olderAdult
                    ? 'Machine chest press'
                    : 'Barbell bench press'));

    final chestSecondary = isBodyweight
        ? 'Incline Push-Ups'
        : isHome
            ? 'Incline dumbbell press'
            : (hasShoulder
                ? 'Neutral-Grip Incline Dumbbell Press'
                : 'Incline dumbbell press');

    final shoulderCompound = isBodyweight
        ? (hasShoulder ? 'Incline Pike Push-Ups' : 'Pike push-up')
        : isHome
            ? (hasShoulder
                ? 'Neutral-Grip Dumbbell Shoulder Press'
                : 'Dumbbell shoulder press')
            : (hasShoulder
                ? 'Neutral-Grip Dumbbell Shoulder Press'
                : (avoidHeavyAxial
                    ? 'Dumbbell shoulder press'
                    : 'Overhead press'));

    final rowPrimary = isBodyweight
        ? 'Inverted row'
        : isHome
            ? (hasBack || avoidHeavyAxial
                ? 'Chest-Supported Dumbbell Row'
                : 'Single-arm dumbbell row')
            : (hasBack || avoidHeavyAxial
                ? 'Chest-Supported Machine Row'
                : 'Barbell row');

    final verticalPull = isBodyweight
        ? 'Pull-Ups (or Assisted)'
        : isHome
            ? 'Band Lat Pulldown'
            : 'Lat pulldown';

    final lateralIso = isBodyweight
        ? 'Plank Shoulder Taps'
        : isHome
            ? 'Lateral raise'
            : (hasShoulder ? 'Neutral-Grip Lateral Raise' : 'Lateral raise');

    final rearDeltIso = isBodyweight
        ? 'Prone Y-T-W Raises'
        : isHome
            ? 'Band Face Pulls'
            : 'Face pull';

    final tricepIso = isBodyweight
        ? 'Bench dip'
        : isHome
            ? 'Overhead tricep extension'
            : 'Cable tricep pushdown';

    final bicepIso = isBodyweight
        ? 'Chin-Up Hold / Isometric Curl'
        : 'Dumbbell bicep curl';

    final legIso = isBodyweight
        ? 'Calf Raises'
        : isHome
            ? 'Standing calf raise'
            : 'Seated leg curl';

    final coreIso = 'Plank';

    List<Exercise> trimCount(List<Exercise> list) =>
        list.take(maxExercises).toList();

    List<({String name, List<Exercise> exercises})> plan;

    if (bracket == AgeBracket.olderAdult) {
      // 60+: Joint-friendly Full Body low-impact routines with conservative volume
      final sessionCount = p.daysPerWeek.clamp(2, 3);
      plan = [
        (
          name: 'A — Full Body (Joint-Friendly)',
          exercises: trimCount([
            comp(squatPrimary),
            comp(chestPrimary),
            comp(rowPrimary),
            iso(coreIso),
          ]),
        ),
        (
          name: 'B — Full Body (Low-Impact)',
          exercises: trimCount([
            comp(hingePrimary),
            comp(verticalPull),
            comp(shoulderCompound),
            iso(legIso),
          ]),
        ),
        if (sessionCount >= 3)
          (
            name: 'C — Full Body (Mobility & Stability)',
            exercises: trimCount([
              comp(legSecondary),
              comp(chestSecondary),
              iso(rearDeltIso),
              iso(coreIso),
            ]),
          ),
      ];
    } else if (p.daysPerWeek <= 2) {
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
            comp(isBodyweight ? 'Wide Push-Ups' : 'Machine chest press'),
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
                : (isHome ? 'Two-Arm Band Row' : 'Seated cable row')),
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
            iso('Standing calf raise'),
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
                : (isHome ? 'Two-Arm Band Row' : 'Seated cable row')),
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
            iso('Standing calf raise'),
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
