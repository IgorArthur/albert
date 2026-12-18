import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_kb_datasource.dart';
import 'package:albert/features/coach/domain/entities/knowledge_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('coach_kb.json loads cleanly with unique ids and non-empty snippets', () {
    final raw = File('assets/data/coach_kb.json').readAsStringSync();
    final kb = CoachKbDataSource(enableRemote: false).parseJson(raw);

    expect(kb.version, greaterThanOrEqualTo(1));
    expect(kb.cards.length, greaterThanOrEqualTo(30));

    final ids = <String>{};
    for (final card in kb.cards) {
      expect(ids.add(card.id), isTrue, reason: 'Duplicate KB card id: ${card.id}');
      expect(card.title, isNotEmpty);
      expect(card.tags, isNotEmpty, reason: 'Missing tags on ${card.id}');
      expect(card.snippet, isNotEmpty, reason: 'Empty snippet on ${card.id}');
    }

    expect(
      kb.cards.where((c) => c.category == KnowledgeCategory.sport).length,
      greaterThanOrEqualTo(9),
    );
  });
}
