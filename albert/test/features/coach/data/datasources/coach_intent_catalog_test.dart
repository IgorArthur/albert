import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_intent_catalog_datasource.dart';
import 'package:albert/features/coach/domain/entities/coach_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('coach_intents.json loads, has unique ids, and valid prompts/slots', () {
    final raw = File('assets/data/coach_intents.json').readAsStringSync();
    final catalog = CoachIntentCatalogDataSource().parseJson(raw);

    expect(catalog.version, greaterThanOrEqualTo(1));
    expect(catalog.intents, isNotEmpty);

    final ids = <String>{};
    for (final intent in catalog.intents) {
      expect(ids.add(intent.id), isTrue, reason: 'Duplicate id: ${intent.id}');
      expect(intent.triggers, isNotEmpty, reason: 'No triggers: ${intent.id}');
      if (intent.type == IntentType.llm) {
        expect(intent.prompt, isNotEmpty, reason: 'Empty prompt: ${intent.id}');
        final placeholders = RegExp(r'\{(\w+)\}')
            .allMatches(intent.prompt)
            .map((m) => m.group(1)!)
            .toSet();
        for (final ph in placeholders) {
          expect(
            intent.slots.containsKey(ph),
            isTrue,
            reason: 'Missing slot "$ph" in ${intent.id}',
          );
        }
      } else {
        expect(intent.answer['en'], isNotEmpty);
        expect(intent.answer['pt'], isNotEmpty);
      }
    }
  });
}
