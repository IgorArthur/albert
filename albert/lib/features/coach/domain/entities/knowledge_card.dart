enum KnowledgeCategory { exercise, sport, nutrition }

class KnowledgeCard {
  const KnowledgeCard({
    required this.id,
    required this.category,
    required this.title,
    required this.normalizedTitle,
    required this.tags,
    required this.snippet,
    this.pattern,
    this.equipment = const [],
    this.contraindications = const [],
    this.safeFor = const [],
  });

  final String id;
  final KnowledgeCategory category;
  final String title;
  final String normalizedTitle;
  final List<String> tags;
  final String snippet;
  final String? pattern;
  final List<String> equipment;
  final List<String> contraindications;
  final List<String> safeFor;
}

class KnowledgeBase {
  const KnowledgeBase({
    required this.version,
    required this.cards,
  });

  final int version;
  final List<KnowledgeCard> cards;

  KnowledgeCard? byId(String id) {
    for (final c in cards) {
      if (c.id == id) return c;
    }
    return null;
  }
}
