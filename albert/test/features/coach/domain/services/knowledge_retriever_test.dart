import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_kb_datasource.dart';
import 'package:albert/features/coach/domain/services/knowledge_retriever.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late KnowledgeRetriever retriever;

  setUpAll(() {
    final raw = File('assets/data/coach_kb.json').readAsStringSync();
    final kb = CoachKbDataSource(enableRemote: false).parseJson(raw);
    retriever = KnowledgeRetriever(kb);
  });

  group('KnowledgeRetriever (On-Device RAG)', () {
    test('returns empty list for greetings and small talk (0 extra tokens)', () {
      expect(retriever.retrieve('hi albert!'), isEmpty);
      expect(retriever.retrieve('obrigado pelo treino, valeu!'), isEmpty);
      expect(retriever.formatPromptBlock(const []), isEmpty);
    });

    test('retrieves Portuguese lower-back swap cards for lumbar pain query', () {
      final results = retriever.retrieve(
        'estou com dor na lombar ao fazer remada curvada',
        topK: 3,
      );

      expect(results, isNotEmpty);
      final ids = results.map((c) => c.id).toList();
      expect(
        ids,
        anyOf(
          contains('ex_chest_supported_row'),
          contains('ex_barbell_row'),
        ),
      );
    });

    test('retrieves Sport Prep card when user asks for a running workout or has Running context', () {
      final byQuery = retriever.retrieve('gym exercises for a 10k runner');
      expect(byQuery.map((c) => c.id), contains('sport_running'));

      final byContext = retriever.retrieve(
        'build me a workout routine',
        context: const RetrievalContext(
          sport: 'Running',
          place: 'Full Gym',
          limitations: ['Knee'],
        ),
      );
      final ctxIds = byContext.map((c) => c.id).toList();
      expect(ctxIds, contains('sport_running'));
      // Also surfaces knee-safe exercise guidance
      expect(byContext.any((c) => c.safeFor.contains('knee')), isTrue);
    });

    test('retrieves Brazilian whole-food protein card for Portuguese nutrition query', () {
      final results =
          retriever.retrieve('quais alimentos tem boa proteina como frango e ovo');
      expect(results.map((c) => c.id), contains('nut_protein_staples'));
      final block = retriever.formatPromptBlock(results);
      expect(block, startsWith('[Knowledge:\n- '));
    });
  });
}
