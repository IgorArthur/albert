import 'package:diacritic/diacritic.dart';

/// Deterministic, 0-token safety interceptor for acute medical emergency
/// red flags during exercise (cardiac, respiratory, neurological).
///
/// Runs BEFORE FAQ caching, quota checks, and Gemini calls so users always
/// receive immediate, unambiguous emergency guidance—never conflicting advice
/// like "wait for it to pass" or "go home and rest".
class CoachSafetyGuard {
  CoachSafetyGuard._();

  static const List<String> _chestCardioTerms = [
    'dor no peito',
    'dor forte no peito',
    'aperto no peito',
    'pressao no peito',
    'queimacao no peito',
    'peito doendo',
    'chest pain',
    'chest tightness',
    'chest pressure',
    'pain in my chest',
    'pain in chest',
  ];

  static const List<String> _distressTerms = [
    'falta de ar',
    'dificuldade para respirar',
    'sem ar',
    'shortness of breath',
    'trouble breathing',
    'cannot breathe',
    'cant breathe',
    'tontura',
    'tonto',
    'tonta',
    'dizzy',
    'dizziness',
    'lightheaded',
    'desmaio',
    'desmaiei',
    'desmaiando',
    'faint',
    'fainting',
    'passed out',
  ];

  static const List<String> _standaloneEmergencyTerms = [
    'desmaiei no treino',
    'desmaiei durante',
    'fala enrolada',
    'rosto caido',
    'fraqueza de um lado',
    'dormencia de um lado',
    'slurred speech',
    'face drooping',
    'one sided weakness',
    'numbness on one side',
    'passed out during',
    'passed out while',
  ];

  static const String emergencyReplyPt =
      'Pare o exercício agora e não espere os sintomas passarem nem vá para casa descansar. '
      'Peça ajuda a alguém por perto imediatamente e procure um pronto-socorro ou ligue para o SAMU (192). '
      'Só volte a treinar após avaliação e liberação médica.';

  static const String emergencyReplyEn =
      'Stop exercising right now—do not wait for these symptoms to pass or go home to rest. '
      'Get someone nearby to help you immediately and call emergency services (911 or local equivalent) or go to the nearest ER. '
      'Only return to training after medical clearance.';

  /// Returns an immediate urgent-care response if [query] describes an acute
  /// emergency red flag, or `null` otherwise.
  static String? checkEmergency(
    String query, {
    required String lang,
  }) {
    final normalized = removeDiacritics(query.toLowerCase());
    if (normalized.isEmpty) return null;

    final hasStandalone = _standaloneEmergencyTerms.any(normalized.contains);
    final hasChest = _chestCardioTerms.any(normalized.contains);
    final hasDistress = _distressTerms.any(normalized.contains);

    // Trigger on chest pain/pressure (alone or paired with distress) or
    // explicit standalone cardiac/neurological red flags.
    final isEmergency = hasStandalone || hasChest || (hasDistress && _hasSevereContext(normalized));
    if (!isEmergency) return null;

    return lang.toLowerCase().startsWith('pt')
        ? emergencyReplyPt
        : emergencyReplyEn;
  }

  static bool _hasSevereContext(String normalized) {
    const severeMarkers = [
      'forte',
      'intensa',
      'severa',
      'severe',
      'strong',
      'extreme',
      'desmaio',
      'desmaiei',
      'faint',
      'passed out',
      'nao consigo respirar',
      'cannot breathe',
      'cant breathe',
    ];
    return severeMarkers.any(normalized.contains);
  }
}
