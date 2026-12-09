import '../entities/coach_intent.dart';
import '../entities/intent_match.dart';
import 'text_normalizer.dart';

class IntentMatcher {
  IntentMatcher(this.catalog);

  final CoachIntentCatalog catalog;

  static const _ptMarkers = {
    'o', 'a', 'os', 'as', 'de', 'do', 'da', 'para', 'pra', 'como', 'quanto',
    'qual', 'quero', 'preciso', 'voce', 'uma', 'um', 'que', 'treino',
    'exercicio',
  };

  static const _enMarkers = {
    'the', 'for', 'how', 'what', 'to', 'is', 'i', 'want', 'need', 'you',
    'do', 'does', 'my', 'give', 'me',
  };

  String detectLanguage(List<String> tokens, {String fallbackLang = 'pt'}) {
    var ptScore = 0;
    var enScore = 0;
    for (final t in tokens) {
      if (_ptMarkers.contains(t)) ptScore++;
      if (_enMarkers.contains(t)) enScore++;
    }
    if (ptScore > enScore) return 'pt';
    if (enScore > ptScore) return 'en';
    return fallbackLang;
  }

  IntentMatch? match(String raw, {String fallbackLang = 'pt'}) {
    final tokens = tokenize(raw);
    if (tokens.isEmpty || tokens.length > catalog.maxTokens) return null;

    final gramSet = grams(tokens);
    for (final blocker in catalog.blockers) {
      if (gramSet.contains(blocker)) return null;
    }

    final lang = detectLanguage(tokens, fallbackLang: fallbackLang);
    final content =
        tokens.where((t) => !catalog.stopwords.contains(t)).toList();

    _Candidate? best;
    var tied = false;

    for (final intent in catalog.intents) {
      final candidate = _scoreIntent(intent, gramSet, content);
      if (candidate == null) continue;

      if (best == null || candidate.score > best.score) {
        best = candidate;
        tied = false;
      } else if (candidate.score == best.score &&
          candidate.intentId != best.intentId) {
        tied = true;
      }
    }

    if (best == null || tied) return null;
    return IntentMatch(best.intentId, best.slots, lang);
  }

  _Candidate? _scoreIntent(
    CoachIntent intent,
    Set<String> gramSet,
    List<String> content,
  ) {
    final consumed = <String>{};

    // a. Every trigger group must have at least one hit.
    for (final group in intent.triggers) {
      String? hitTerm;
      for (final term in group) {
        if (gramSet.contains(term)) {
          if (hitTerm == null || term.length > hitTerm.length) {
            hitTerm = term;
          }
        }
      }
      if (hitTerm == null) return null;
      consumed.addAll(hitTerm.split(' '));
    }

    // b. Fill slots: longest matching synonym wins; tie across different values => ambiguous.
    final filledSlots = <String, String>{};
    for (final slotEntry in intent.slots.entries) {
      final slotName = slotEntry.key;
      String? winningValue;
      String? winningTerm;
      var ambiguous = false;

      final matchedTerms = <String, List<String>>{};
      for (final valueEntry in slotEntry.value.entries) {
        final valueId = valueEntry.key;
        for (final syn in valueEntry.value) {
          if (!gramSet.contains(syn)) continue;
          matchedTerms.putIfAbsent(valueId, () => []).add(syn);
          final synLen = syn.split(' ').length;
          final winLen = winningTerm?.split(' ').length ?? 0;

          if (winningTerm == null ||
              synLen > winLen ||
              (synLen == winLen && syn.length > winningTerm.length)) {
            winningValue = valueId;
            winningTerm = syn;
            ambiguous = false;
          } else if (synLen == winLen &&
              syn.length == winningTerm.length &&
              winningValue != valueId) {
            ambiguous = true;
          }
        }
      }

      if (!ambiguous && winningValue != null && winningTerm != null) {
        for (final otherEntry in matchedTerms.entries) {
          if (otherEntry.key == winningValue) continue;
          final allContained =
              otherEntry.value.every((t) => winningTerm!.contains(t));
          if (!allContained) {
            ambiguous = true;
            break;
          }
        }
      }

      if (ambiguous) return null;
      if (winningValue != null && winningTerm != null) {
        filledSlots[slotName] = winningValue;
        consumed.addAll(winningTerm.split(' '));
      }
    }

    // c. Required slots and minSlots.
    for (final req in intent.requiredSlots) {
      if (!filledSlots.containsKey(req)) return null;
    }
    if (filledSlots.length < intent.minSlots) return null;

    // d. Residual check.
    final residual = content.where((t) => !consumed.contains(t)).toList();
    if (residual.length > intent.maxResidual) return null;
    if (residual.any((t) => RegExp(r'\d').hasMatch(t))) return null;

    // e. Score.
    final score = intent.triggers.length * 2 + filledSlots.length;
    return _Candidate(intent.id, filledSlots, score);
  }
}

class _Candidate {
  const _Candidate(this.intentId, this.slots, this.score);
  final String intentId;
  final Map<String, String> slots;
  final int score;
}
