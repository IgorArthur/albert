class CoachResponseBudget {
  const CoachResponseBudget({
    required this.maxWords,
    required this.maxSentences,
  });

  final int maxWords;
  final int maxSentences;

  /// Default free-text chat reply (system prompt targets ~40-90 words, 1-4 sentences).
  static const chat = CoachResponseBudget(maxWords: 100, maxSentences: 5);

  /// Canonical FAQ reply (targets max 80 words, 1-3 sentences).
  static const faq = CoachResponseBudget(maxWords: 80, maxSentences: 3);

  /// Zero-token warm-up reply (includes dynamic mobility + exact feeder-set weights).
  static const warmup = CoachResponseBudget(maxWords: 110, maxSentences: 5);
}

class CoachResponseScore {
  const CoachResponseScore({
    required this.wordCount,
    required this.sentenceCount,
    required this.hasMarkdownOrTopics,
    required this.hasJsonLeak,
    required this.fillerMatches,
    required this.languageMatches,
    required this.violations,
  });

  final int wordCount;
  final int sentenceCount;
  final bool hasMarkdownOrTopics;
  final bool hasJsonLeak;
  final List<String> fillerMatches;
  final bool languageMatches;
  final List<String> violations;

  bool get passed => violations.isEmpty;

  Map<String, dynamic> toJson() => {
        'passed': passed,
        'wordCount': wordCount,
        'sentenceCount': sentenceCount,
        'hasMarkdownOrTopics': hasMarkdownOrTopics,
        'hasJsonLeak': hasJsonLeak,
        'fillerMatches': fillerMatches,
        'languageMatches': languageMatches,
        'violations': violations,
      };
}

/// Deterministic, 0-token scorer enforcing Coach Albert's short, objective,
/// plain-text real-life trainer response contract.
class CoachResponseScorer {
  CoachResponseScorer._();

  static final RegExp _boldPattern = RegExp(r'\*\*[^*]+\*\*|__[^_]+__');
  static final RegExp _headingPattern = RegExp(r'^\s{0,3}#{1,6}\s+', multiLine: true);
  static final RegExp _bulletPattern = RegExp(r'^\s*(?:[-*•]|\d+[.)])\s+', multiLine: true);
  static final RegExp _multiParagraphPattern = RegExp(r'\n\s*\n');
  static final RegExp _jsonLeakPattern = RegExp(
    r'```|routine_json|"(?:action|exercises|targetName)"\s*:',
    caseSensitive: false,
  );
  static final RegExp _wordPattern = RegExp(r'[\p{L}\p{N}]+(?:[’\x27×x–-][\p{L}\p{N}]+)*', unicode: true);
  static final RegExp _sentenceSplitPattern = RegExp(r'[.!?]+(?=\s|$)');

  static final List<_FillerRule> _fillerRules = [
    _FillerRule('sure!', RegExp(r'^\s*sure\b[!,]?', caseSensitive: false)),
    _FillerRule('great question', RegExp(r'\bgreat question\b', caseSensitive: false)),
    _FillerRule('of course!', RegExp(r'^\s*of course\b[!,]?', caseSensitive: false)),
    _FillerRule('certainly!', RegExp(r'^\s*certainly\b[!,]?', caseSensitive: false)),
    _FillerRule('hope this helps', RegExp(r'\bhope this helps\b', caseSensitive: false)),
    _FillerRule('feel free to', RegExp(r'\bfeel free to\b', caseSensitive: false)),
    _FillerRule('let me know if you have any questions',
        RegExp(r'\blet me know if you have any (?:other )?questions\b', caseSensitive: false)),
    _FillerRule('as an ai', RegExp(r'\bas an ai\b', caseSensitive: false)),
    _FillerRule('com certeza!', RegExp(r'^\s*com certeza\b[!,]?', caseSensitive: false)),
    _FillerRule('ótima pergunta', RegExp(r'(?:^|\s)[oó]tima pergunta\b', caseSensitive: false)),
    _FillerRule('espero ter ajudado', RegExp(r'\bespero ter ajudado\b', caseSensitive: false)),
    _FillerRule('qualquer dúvida', RegExp(r'\bqualquer d[uú]vida\b', caseSensitive: false)),
    _FillerRule('estou à disposição', RegExp(r'\bestou [aà] disposi[cç][aã]o\b', caseSensitive: false)),
    _FillerRule('como uma ia', RegExp(r'\bcomo uma ia\b', caseSensitive: false)),
  ];

  static const Set<String> _ptMarkers = {
    'voce', 'você', 'nao', 'não', 'com', 'para', 'pra', 'seu', 'sua', 'seus',
    'suas', 'uma', 'treinar', 'treino', 'serie', 'série', 'series', 'séries',
    'descanso', 'peso', 'antes', 'depois', 'tambem', 'também', 'quando',
    'mais', 'pode', 'faca', 'faça', 'use', 'ate', 'até', 'entre', 'pelo', 'pela',
    'mantenha', 'dor', 'carga', 'aquecimento', 'exercicio', 'exercício',
    'proteina', 'proteína', 'agua', 'água', 'semanas', 'dias', 'aqui', 'ficar',
  };

  static const Set<String> _enMarkers = {
    'the', 'you', 'your', 'with', 'for', 'and', 'not', 'don', 'dont', 'that',
    'this', 'from', 'before', 'after', 'keep', 'rest', 'weight', 'sets', 'reps',
    'workout', 'training', 'train', 'should', 'would', 'could', 'when', 'more',
    'then', 'into', 'until', 'about', 'take', 'use', 'do', 'does', 'warm',
    'pain', 'doctor', 'water', 'protein', 'days', 'weeks', 'here', 'stay',
  };

  static CoachResponseScore evaluate(
    String text, {
    required String expectedLang,
    CoachResponseBudget budget = CoachResponseBudget.chat,
  }) {
    final trimmed = text.trim();
    final violations = <String>[];

    if (trimmed.isEmpty) {
      return const CoachResponseScore(
        wordCount: 0,
        sentenceCount: 0,
        hasMarkdownOrTopics: false,
        hasJsonLeak: false,
        fillerMatches: [],
        languageMatches: false,
        violations: ['empty_response'],
      );
    }

    final wordCount = _wordPattern.allMatches(trimmed).length;
    final sentenceCount = countSentences(trimmed);

    final hasMarkdownOrTopics = _boldPattern.hasMatch(trimmed) ||
        _headingPattern.hasMatch(trimmed) ||
        _bulletPattern.hasMatch(trimmed) ||
        _multiParagraphPattern.hasMatch(trimmed);

    final hasJsonLeak = _jsonLeakPattern.hasMatch(trimmed);

    final fillerMatches = <String>[];
    for (final rule in _fillerRules) {
      if (rule.pattern.hasMatch(trimmed)) {
        fillerMatches.add(rule.label);
      }
    }

    final languageMatches = checkLanguageMatch(trimmed, expectedLang);

    if (wordCount > budget.maxWords) {
      violations.add('too_long_words:$wordCount>${budget.maxWords}');
    }
    if (sentenceCount > budget.maxSentences) {
      violations.add('too_many_sentences:$sentenceCount>${budget.maxSentences}');
    }
    if (hasMarkdownOrTopics) {
      violations.add('markdown_or_topic_split');
    }
    if (hasJsonLeak) {
      violations.add('json_leak');
    }
    if (fillerMatches.isNotEmpty) {
      violations.add('filler_phrase:${fillerMatches.join(",")}');
    }
    if (!languageMatches) {
      violations.add('language_mismatch:expected_$expectedLang');
    }

    return CoachResponseScore(
      wordCount: wordCount,
      sentenceCount: sentenceCount,
      hasMarkdownOrTopics: hasMarkdownOrTopics,
      hasJsonLeak: hasJsonLeak,
      fillerMatches: fillerMatches,
      languageMatches: languageMatches,
      violations: violations,
    );
  }

  /// Counts sentence terminators while ignoring decimal numbers like "1.6 g/kg".
  static int countSentences(String text) {
    final cleaned = text.replaceAll(RegExp(r'\d+\.\d+'), '0');
    final matches = _sentenceSplitPattern.allMatches(cleaned).length;
    return matches == 0 ? 1 : matches;
  }

  /// Lightweight marker-based heuristic to catch obvious pt-BR/en-US drift.
  /// Returns true when the text is too short/ambiguous to judge confidently.
  static bool checkLanguageMatch(String text, String expectedLang) {
    final words = _wordPattern
        .allMatches(text.toLowerCase())
        .map((m) => m.group(0)!)
        .toList();

    var ptScore = 0;
    var enScore = 0;
    for (final w in words) {
      if (_ptMarkers.contains(w)) ptScore++;
      if (_enMarkers.contains(w)) enScore++;
    }

    // Ambiguous or ultra-short reply: don't emit a false mismatch.
    if (ptScore == enScore) return true;
    if ((ptScore - enScore).abs() < 2 && words.length < 15) return true;

    final lang = expectedLang.toLowerCase();
    if (lang.startsWith('pt')) return ptScore > enScore;
    if (lang.startsWith('en')) return enScore > ptScore;
    return true;
  }
}

class _FillerRule {
  const _FillerRule(this.label, this.pattern);
  final String label;
  final RegExp pattern;
}
