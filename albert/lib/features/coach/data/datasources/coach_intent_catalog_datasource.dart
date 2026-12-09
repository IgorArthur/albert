import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/entities/coach_intent.dart';
import '../../domain/services/text_normalizer.dart';

class CoachIntentCatalogDataSource {
  static const defaultAssetPath = 'assets/data/coach_intents.json';

  Future<CoachIntentCatalog> loadFromAsset([
    String path = defaultAssetPath,
  ]) async {
    final rawJson = await rootBundle.loadString(path);
    return parseJson(rawJson);
  }

  CoachIntentCatalog parseJson(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    final version = (map['version'] as num?)?.toInt() ?? 1;
    final maxTokens = (map['maxTokens'] as num?)?.toInt() ?? 14;

    final stopwords = (map['stopwords'] as List? ?? const [])
        .map((e) => normalizePhrase(e.toString()))
        .where((s) => s.isNotEmpty)
        .toSet();

    final blockers = (map['blockers'] as List? ?? const [])
        .map((e) => normalizePhrase(e.toString()))
        .where((s) => s.isNotEmpty)
        .toSet();

    final intents = (map['intents'] as List? ?? const []).map((rawIntent) {
      final m = rawIntent as Map<String, dynamic>;
      final typeStr = m['type'] as String? ?? 'llm';
      final type =
          typeStr == 'static' ? IntentType.staticAnswer : IntentType.llm;

      final triggers = (m['triggers'] as List? ?? const []).map((group) {
        return (group as List)
            .map((term) => normalizePhrase(term.toString()))
            .where((s) => s.isNotEmpty)
            .toList();
      }).toList();

      final slotsRaw = m['slots'] as Map<String, dynamic>? ?? const {};
      final slots = <String, Map<String, List<String>>>{};
      for (final slotEntry in slotsRaw.entries) {
        final valuesMap = slotEntry.value as Map<String, dynamic>;
        slots[slotEntry.key] = {
          for (final valEntry in valuesMap.entries)
            valEntry.key: (valEntry.value as List)
                .map((syn) => normalizePhrase(syn.toString()))
                .where((s) => s.isNotEmpty)
                .toList(),
        };
      }

      final answerRaw = m['answer'] as Map<String, dynamic>? ?? const {};
      final answer = {
        for (final e in answerRaw.entries) e.key: e.value.toString(),
      };

      return CoachIntent(
        id: m['id'] as String,
        type: type,
        group: m['group'] as String? ?? 'training',
        triggers: triggers,
        slots: slots,
        requiredSlots:
            (m['requiredSlots'] as List? ?? const []).cast<String>(),
        minSlots: (m['minSlots'] as num?)?.toInt() ?? 0,
        maxResidual: (m['maxResidual'] as num?)?.toInt() ?? 2,
        prompt: m['prompt'] as String? ?? '',
        answer: answer,
        ttlDays: (m['ttlDays'] as num?)?.toInt() ?? 60,
        medicalSensitive: m['medicalSensitive'] as bool? ?? false,
      );
    }).toList();

    return CoachIntentCatalog(
      version: version,
      maxTokens: maxTokens,
      stopwords: stopwords,
      blockers: blockers,
      intents: intents,
    );
  }
}
