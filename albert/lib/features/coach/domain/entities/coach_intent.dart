enum IntentType { llm, staticAnswer }

class CoachIntent {
  const CoachIntent({
    required this.id,
    required this.type,
    required this.group,
    required this.triggers,
    this.slots = const {},
    this.requiredSlots = const [],
    this.minSlots = 0,
    this.maxResidual = 2,
    this.prompt = '',
    this.answer = const {},
    this.ttlDays = 60,
    this.medicalSensitive = false,
  });

  final String id;
  final IntentType type;
  final String group;
  final List<List<String>> triggers;
  final Map<String, Map<String, List<String>>> slots;
  final List<String> requiredSlots;
  final int minSlots;
  final int maxResidual;
  final String prompt;
  final Map<String, String> answer;
  final int ttlDays;
  final bool medicalSensitive;
}

class CoachIntentCatalog {
  const CoachIntentCatalog({
    required this.version,
    required this.maxTokens,
    required this.stopwords,
    required this.blockers,
    required this.intents,
  });

  final int version;
  final int maxTokens;
  final Set<String> stopwords;
  final Set<String> blockers;
  final List<CoachIntent> intents;

  CoachIntent? byId(String id) {
    for (final intent in intents) {
      if (intent.id == id) return intent;
    }
    return null;
  }
}
