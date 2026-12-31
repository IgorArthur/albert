import '../../../workouts/data/hive/routine.dart';
import '../../../workouts/data/hive/workout_session.dart';

enum CoachSuggestOption {
  nextWorkout,
  reviewLibrary,
  adaptPainOrEquipment,
  warmUp,
}

class BuiltSuggestPrompt {
  const BuiltSuggestPrompt({
    required this.userMessage,
    required this.llmPrompt,
  });

  final String userMessage;
  final String llmPrompt;
}

class CoachSuggestService {
  const CoachSuggestService._();

  /// Filters quick-action options based on whether the user already has saved
  /// workout routines with exercises.
  static List<CoachSuggestOption> availableOptions({
    required bool hasRoutines,
  }) {
    if (!hasRoutines) {
      return const [
        CoachSuggestOption.nextWorkout,
        CoachSuggestOption.adaptPainOrEquipment,
        CoachSuggestOption.warmUp,
      ];
    }
    return const [
      CoachSuggestOption.nextWorkout,
      CoachSuggestOption.reviewLibrary,
      CoachSuggestOption.adaptPainOrEquipment,
      CoachSuggestOption.warmUp,
    ];
  }

  /// Rotates through the user's routines based on the most recently finished
  /// session so Push -> Pull -> Legs advances naturally.
  static Routine? pickNextDueRoutine(
    List<Routine> routines,
    List<WorkoutSession> finishedSessions,
  ) {
    final valid = routines.where((r) => r.exercises.isNotEmpty).toList();
    if (valid.isEmpty) return null;
    if (finishedSessions.isEmpty) return valid.first;

    final sorted = [...finishedSessions]
      ..sort((a, b) =>
          (b.finishedAt ?? b.startedAt).compareTo(a.finishedAt ?? a.startedAt));
    final last = sorted.first;

    var idx = valid.indexWhere((r) => r.id == last.routineId);
    if (idx == -1) {
      final lastName = last.routineName.trim().toLowerCase();
      idx = valid.indexWhere((r) => r.name.trim().toLowerCase() == lastName);
    }
    if (idx == -1) return valid.first;
    return valid[(idx + 1) % valid.length];
  }

  /// Deterministic, 0-token warm-up tailored to the user's upcoming routine and
  /// first compound lift working weight. Costs 0 Gemini tokens and 0 quota.
  static ({String userMessage, String coachReply}) buildZeroTokenWarmUp({
    required Routine? nextRoutine,
    required bool isPt,
  }) {
    final userMsg = isPt
        ? (nextRoutine != null
            ? 'Qual aquecimento devo fazer para o treino "${nextRoutine.name}"?'
            : 'Qual aquecimento devo fazer antes do meu próximo treino?')
        : (nextRoutine != null
            ? 'What warm-up should I do before my "${nextRoutine.name}" workout?'
            : 'What warm-up should I do before my next workout?');

    if (nextRoutine == null || nextRoutine.exercises.isEmpty) {
      final reply = isPt
          ? '🔥 Sugestão do Coach:\n'
              'Faça 3 min leves de caminhada inclinada ou bike só para aquecer, '
              'depois 10 rotações torácicas, 10 círculos de ombro e 10 agachamentos '
              'livres controlados. No primeiro exercício multiarticular, faça 1×12 com '
              '~40% da carga e 1×8 com ~60% antes de começar as séries valendo.'
          : '🔥 Coach suggestion:\n'
              'Start with 3 easy minutes on the bike or incline walk to warm up, '
              'then do 10 thoracic rotations, 10 shoulder circles, and 10 controlled '
              'bodyweight squats. On your first compound lift, run 1×12 at ~40% and '
              '1×8 at ~60% of your working weight without fatiguing yourself.';
      return (userMessage: userMsg, coachReply: reply);
    }

    final names =
        nextRoutine.exercises.map((e) => e.name.toLowerCase()).join(' ');
    final hasLower = RegExp(
      r'squat|agach|leg|perna|lunge|afundo|passada|deadlift|terra|stiff|rdl|hip|glute|panturrilha|calf|extensora|flexora',
    ).hasMatch(names);
    final hasPush = RegExp(
      r'bench|supino|press|desenvolvimento|push|flexao|dip|paralela|fly|crucifixo|tricep|elevacao|lateral|shoulder|ombro',
    ).hasMatch(names);
    final hasPull = RegExp(
      r'row|remada|pull|puxada|barra|lat|chin|curl|rosca|bicep|face pull|rear',
    ).hasMatch(names);

    final mobilityParts = <String>[];
    if (hasLower) {
      mobilityParts.add(isPt
          ? 'Tornozelo e quadril pedem 10 avanços dinâmicos na parede e 10 balanços de quadril por lado'
          : 'Do 10 dynamic wall ankle rocks and 10 hip swings per side');
    }
    if (hasPush) {
      mobilityParts.add(isPt
          ? 'Faça 12 rotações externas leves para ombro e escápula mais 10 aberturas torácicas'
          : 'Do 12 light band external rotations for your shoulders and 10 thoracic open-books');
    }
    if (hasPull) {
      mobilityParts.add(isPt
          ? 'Faça 12 retrações escapulares leves e 10 rotações de tronco'
          : 'Do 12 light scapular retractions and 10 torso rotations');
    }
    if (mobilityParts.isEmpty) {
      mobilityParts.add(isPt
          ? 'Faça 10 rotações torácicas, 10 círculos de ombro e 10 agachamentos livres controlados'
          : 'Do 10 thoracic rotations, 10 shoulder circles, and 10 controlled bodyweight squats');
    }

    final first = nextRoutine.exercises.first;
    final String feederLine;
    if (first.kg >= 5) {
      final set1Kg = _roundLoad(first.kg * 0.45);
      final set2Kg = _roundLoad(first.kg * 0.65);
      feederLine = isPt
          ? 'Depois, no ${first.name}, faça 12 reps com ${_fmtKg(set1Kg)} kg e 6–8 reps com ${_fmtKg(set2Kg)} kg, descansando 60–90s antes das ${first.sets}×${first.reps} com ${_fmtKg(first.kg)} kg.'
          : 'Then on ${first.name}, hit 12 reps at ${_fmtKg(set1Kg)} kg and 6–8 reps at ${_fmtKg(set2Kg)} kg, resting 60–90s before your ${first.sets}×${first.reps} at ${_fmtKg(first.kg)} kg.';
    } else {
      feederLine = isPt
          ? 'Depois, no ${first.name}, faça 1–2 séries leves de 8–12 reps com barra vazia ou carga mínima (~40–50%) só para calibrar a amplitude sem fadiga.'
          : 'Then on ${first.name}, do 1–2 light sets of 8–12 reps with an empty bar or ~40–50% load just to groove your range without fatigue.';
    }

    final intro = isPt
        ? 'Faça 2–3 min leves de caminhada ou bike para elevar a temperatura (pule se já veio andando).'
        : 'Take 2–3 easy minutes on the bike or walk to raise your body temp (skip if you walked in).';
    final reply = isPt
        ? '🔥 Sugestão do Coach:\n$intro ${mobilityParts.join('. ')}. $feederLine'
        : '🔥 Coach suggestion:\n$intro ${mobilityParts.join('. ')}. $feederLine';

    return (userMessage: userMsg, coachReply: reply);
  }

  static BuiltSuggestPrompt buildSuggestPrompt({
    required CoachSuggestOption option,
    required List<Routine> routines,
    required List<WorkoutSession> finishedSessions,
    required List<String> limitations,
    required bool isPt,
  }) {
    final validRoutines =
        routines.where((r) => r.exercises.isNotEmpty).toList();
    final nextDue = pickNextDueRoutine(validRoutines, finishedSessions);
    final langRule = isPt
        ? 'Respond in Portuguese (pt-BR) and start your reply with "🔥 Sugestão do Coach:".'
        : 'Respond in English and start your reply with "🔥 Coach suggestion:".';

    switch (option) {
      case CoachSuggestOption.nextWorkout:
        if (validRoutines.isEmpty) {
          final userMsg = isPt
              ? 'Pode criar uma rotina de treino inicial para o meu objetivo?'
              : 'Can you create a starter workout routine for my goal?';
          return BuiltSuggestPrompt(
            userMessage: userMsg,
            llmPrompt: '$userMsg\n'
                '[Directive: $langRule The user has 0 saved routines. Build their first complete 4-6 exercise workout (compounds first, isolations last) matching their profile and include a ```routine_json block with "action":"create".]',
          );
        }
        final userMsg = isPt
            ? 'Pode sugerir meu próximo treino com base nas minhas rotinas e sessões recentes?'
            : 'Can you suggest my next workout based on my routines and recent sessions?';
        final dueDetail = nextDue != null ? _formatRoutineDetail(nextDue) : '';
        return BuiltSuggestPrompt(
          userMessage: userMsg,
          llmPrompt: '$userMsg\n'
              '[Next due routine in rotation: $dueDetail]\n'
              '[Recent sessions: ${_formatRecentSessions(finishedSessions, limit: 4)}]\n'
              '[Directive: $langRule Write a short, direct plain-text reply with no topics, headers, bold text, or bullets. Tell them which routine to train today and 1-2 quick load/execution cues, and only include ```routine_json if an adjustment or new routine is genuinely needed.]',
        );

      case CoachSuggestOption.reviewLibrary:
        final userMsg = isPt
            ? 'Pode avaliar toda a minha biblioteca de treinos e sugerir melhorias?'
            : 'Can you review my entire workout library and suggest improvements?';
        final allDetails =
            validRoutines.take(6).map(_formatRoutineDetail).join(' || ');
        return BuiltSuggestPrompt(
          userMessage: userMsg,
          llmPrompt: '$userMsg\n'
              '[Full Workout Library: $allDetails]\n'
              '[Directive: $langRule Briefly assess split balance, volume, compound-first ordering, and joint safety against the athlete profile. Write one short, objective plain-text paragraph—no topics, headers, bold text, or bullets. Do NOT output any JSON, routine_json, or code blocks in this overview; instead, end by asking which specific workout they want to update first.]',
        );

      case CoachSuggestOption.adaptPainOrEquipment:
        final hasLimits = limitations.isNotEmpty;
        final limText = limitations.join(', ');
        final userMsg = isPt
            ? (hasLimits
                ? 'Pode adaptar meu treino com trocas seguras para minhas limitações ($limText) ou equipamentos ocupados?'
                : 'Pode sugerir adaptações seguras para desconforto articular ou equipamentos ocupados no meu treino?')
            : (hasLimits
                ? 'Can you adapt my workout with safe swaps for my limitations ($limText) or busy equipment?'
                : 'Can you suggest joint-friendly or busy-equipment swaps for my current workout?');
        final targetRoutine = nextDue;
        final detail = targetRoutine != null
            ? '[Target Routine: ${_formatRoutineDetail(targetRoutine)}]\n'
            : '';
        return BuiltSuggestPrompt(
          userMessage: userMsg,
          llmPrompt: '$userMsg\n'
              '$detail'
              '[Directive: $langRule Write a short, objective plain-text reply (no topics, headers, bold text, or bullets) explaining the safest biomechanical swap(s) and busy-gym alternative. If the user has a target routine, include an updated ```routine_json block ("action":"update", "targetName":"${targetRoutine?.name ?? ''}") with the safer swaps applied.]',
        );

      case CoachSuggestOption.warmUp:
        final wu = buildZeroTokenWarmUp(nextRoutine: nextDue, isPt: isPt);
        return BuiltSuggestPrompt(
          userMessage: wu.userMessage,
          llmPrompt: wu.userMessage,
        );
    }
  }

  static String _formatRoutineDetail(Routine r) {
    final exList = r.exercises.map((e) {
      final kgStr = e.kg > 0 ? '@${_fmtKg(e.kg)}kg' : '';
      return '${e.name} ${e.sets}x${e.reps}$kgStr';
    }).join(', ');
    return '${r.name}: [$exList]';
  }

  static String _formatRecentSessions(
    List<WorkoutSession> finishedSessions, {
    int limit = 5,
  }) {
    if (finishedSessions.isEmpty) return 'none logged yet';
    final sorted = [...finishedSessions]
      ..sort((a, b) =>
          (b.finishedAt ?? b.startedAt).compareTo(a.finishedAt ?? a.startedAt));
    return sorted.take(limit).map((s) {
      final d = s.finishedAt ?? s.startedAt;
      final dateStr =
          '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
      final topEx = s.exercises.take(4).map((e) {
        final kgStr = e.kg > 0 ? '@${_fmtKg(e.kg)}kg' : '';
        return '${e.name} ${e.sets}x${e.reps}$kgStr';
      }).join(', ');
      return '$dateStr ${s.routineName} ($topEx)';
    }).join(' | ');
  }

  static double _roundLoad(double raw) => (raw * 2).round() / 2.0;

  static String _fmtKg(double kg) =>
      kg == kg.roundToDouble() ? kg.toInt().toString() : kg.toStringAsFixed(1);
}
