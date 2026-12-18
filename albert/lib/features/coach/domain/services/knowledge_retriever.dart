import 'dart:math' as math;

import '../entities/knowledge_card.dart';
import 'text_normalizer.dart';

class RetrievalContext {
  const RetrievalContext({
    this.sport,
    this.place,
    this.limitations = const [],
  });

  final String? sport;
  final String? place;
  final List<String> limitations;

  String? get equipmentTag {
    final p = (place ?? '').toLowerCase();
    if (p.contains('bodyweight')) return 'bodyweight';
    if (p.contains('home')) return 'home';
    if (p.contains('gym')) return 'full_gym';
    return null;
  }

  Set<String> get normalizedLimitations => limitations
      .map((l) => normalizePhrase(l).replaceAll(' ', '_'))
      .where((l) => l.isNotEmpty)
      .toSet();
}

class KnowledgeRetriever {
  KnowledgeRetriever(this.kb) {
    _buildIndex();
  }

  final KnowledgeBase kb;

  late final Map<String, double> _idf;
  late final Map<String, Set<String>> _cardTokens;
  late final Map<String, Set<String>> _cardTagTokens;

  static const _stopwords = {
    'a', 'an', 'the', 'of', 'for', 'to', 'is', 'are', 'do', 'does', 'can',
    'could', 'would', 'should', 'i', 'me', 'my', 'mine', 'you', 'we', 'it',
    'and', 'or', 'please', 'give', 'show', 'tell', 'want', 'what', 'how',
    'much', 'many', 'which', 'best', 'good', 'some', 'any', 'with', 'in',
    'on', 'about', 'get', 'need', 'like', 'from', 'that', 'this', 'hi',
    'hello', 'hey', 'thank', 'ok', 'okay', 'yes', 'no',
    'o', 'os', 'as', 'um', 'uma', 'de', 'da', 'das', 'dos', 'para',
    'pra', 'pro', 'por', 'com', 'em', 'na', 'que', 'qual', 'quais',
    'quem', 'como', 'quanto', 'quantos', 'quero', 'preciso', 'queria',
    'posso', 'pode', 'voce', 'e', 'ou', 'esta', 'melhor', 'algum', 'favor',
    'sobre', 'se', 'mais', 'meu', 'minha', 'oi', 'ola', 'obrigado', 'valeu',
    'workout', 'treino', 'treinar', 'routine', 'rotina', 'exercise',
    'exercicio', 'plan', 'plano', 'fazer', 'make', 'create', 'criar',
  };

  static const _planRequestTriggers = {
    'workout', 'treino', 'routine', 'rotina', 'plan', 'plano', 'ficha',
    'suggest', 'sugira', 'montar', 'monte', 'create', 'criar',
  };

  void _buildIndex() {
    final df = <String, int>{};
    final cardTokens = <String, Set<String>>{};
    final cardTagTokens = <String, Set<String>>{};

    for (final card in kb.cards) {
      final tagToks = <String>{
        ...card.normalizedTitle.split(' ').where((t) => t.isNotEmpty),
        for (final tag in card.tags)
          ...tag.split(' ').where((t) => t.isNotEmpty),
      }..removeAll(_stopwords);

      final allToks = <String>{
        ...tagToks,
        ...tokenize(card.snippet),
      }..removeAll(_stopwords);

      cardTagTokens[card.id] = tagToks;
      cardTokens[card.id] = allToks;

      for (final tok in allToks) {
        df[tok] = (df[tok] ?? 0) + 1;
      }
    }

    final n = kb.cards.length;
    _idf = {
      for (final entry in df.entries)
        entry.key: math.log(1 + (n - entry.value + 0.5) / (entry.value + 0.5)),
    };
    _cardTokens = cardTokens;
    _cardTagTokens = cardTagTokens;
  }

  List<KnowledgeCard> retrieve(
    String rawQuery, {
    RetrievalContext? context,
    int topK = 3,
    double minScore = 2.2,
  }) {
    final tokens = tokenize(rawQuery);
    if (tokens.isEmpty) return const [];

    final gramSet = grams(tokens);
    final queryContent =
        tokens.where((t) => !_stopwords.contains(t)).toSet();

    final isPlanRequest = tokens.any(_planRequestTriggers.contains);
    final equip = context?.equipmentTag;
    final lims = context?.normalizedLimitations ?? const <String>{};
    final normSport = context?.sport != null
        ? normalizePhrase(context!.sport!)
        : null;

    final scored = <({KnowledgeCard card, double score})>[];

    for (final card in kb.cards) {
      var score = 0.0;

      // 1. Exact phrase matches against normalized title & tags
      if (card.normalizedTitle.isNotEmpty &&
          gramSet.contains(card.normalizedTitle)) {
        score += 5.0;
      }

      for (final tag in card.tags) {
        if (gramSet.contains(tag)) {
          final wordCount = tag.split(' ').length;
          score += 2.8 * wordCount;
        }
      }

      // 2. BM25 IDF-weighted token overlap
      final tagToks = _cardTagTokens[card.id] ?? const <String>{};
      final allToks = _cardTokens[card.id] ?? const <String>{};
      for (final qTok in queryContent) {
        final idf = _idf[qTok] ?? 0.0;
        if (idf <= 0) continue;
        if (tagToks.contains(qTok)) {
          score += 1.4 * idf;
        } else if (allToks.contains(qTok)) {
          score += 0.55 * idf;
        }
      }

      // 3. Profile-aware boosts (when query already touches the topic OR asks for a plan)
      if (context != null) {
        if (normSport != null &&
            normSport.isNotEmpty &&
            card.category == KnowledgeCategory.sport &&
            (isPlanRequest || score > 0) &&
            card.tags.any((t) => t.contains(normSport) || normSport.contains(t))) {
          score += 4.0;
        }

        if (lims.isNotEmpty &&
            card.safeFor.any(lims.contains) &&
            (isPlanRequest || score > 0)) {
          score += isPlanRequest ? 2.6 : 1.5;
        }

        if (score > 0 && equip != null && card.equipment.contains(equip)) {
          score += 0.6;
        }
      }

      if (score >= minScore) {
        scored.add((card: card, score: score));
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.take(topK).map((s) => s.card).toList();
  }

  String formatPromptBlock(List<KnowledgeCard> cards) {
    if (cards.isEmpty) return '';
    final lines = cards.map((c) => '- ${c.snippet}').join('\n');
    return '[Knowledge:\n$lines]';
  }
}
