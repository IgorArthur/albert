// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_cache_local_datasource.dart';
import 'package:albert/features/coach/data/datasources/coach_intent_catalog_datasource.dart';
import 'package:albert/features/coach/data/datasources/coach_kb_datasource.dart';
import 'package:albert/features/coach/domain/services/canonical_prompt_builder.dart';
import 'package:albert/features/coach/domain/services/intent_matcher.dart';
import 'package:albert/features/coach/domain/services/knowledge_retriever.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

int _estimateTokens(String text) => (text.length / 4).ceil();

double _percentile(List<int> sortedMicros, double p) {
  if (sortedMicros.isEmpty) return 0;
  final idx = ((sortedMicros.length - 1) * p).round();
  return sortedMicros[idx].toDouble();
}

void main() {
  late IntentMatcher matcher;
  late KnowledgeRetriever retriever;
  late Map<String, dynamic> golden;

  setUpAll(() {
    final intentsRaw =
        File('assets/data/coach_intents.json').readAsStringSync();
    final catalog = CoachIntentCatalogDataSource().parseJson(intentsRaw);
    matcher = IntentMatcher(catalog);

    final kbRaw = File('assets/data/coach_kb.json').readAsStringSync();
    final kb = CoachKbDataSource(enableRemote: false).parseJson(kbRaw);
    retriever = KnowledgeRetriever(kb);

    final goldenRaw = File(
      'test/features/coach/benchmark/golden_eval_dataset.json',
    ).readAsStringSync();
    golden = jsonDecode(goldenRaw) as Map<String, dynamic>;
  });

  group('Coach Albert — Quantitative AI Benchmarks', () {
    test('1. Intent Matcher: Precision, Recall, 0% False-Positive Safety & Latency', () {
      final positives = (golden['intent_positive'] as List).cast<Map<String, dynamic>>();
      final negatives = (golden['intent_negative'] as List).cast<String>();

      var intentMatches = 0;
      var exactSlotMatches = 0;
      final missedPositives = <String>[];
      final latenciesUs = <int>[];

      for (final item in positives) {
        final q = item['query'] as String;
        final lang = item['lang'] as String;
        final expectedId = item['intentId'] as String;
        final expectedSlots =
            Map<String, String>.from(item['slots'] as Map? ?? const {});

        final sw = Stopwatch()..start();
        final res = matcher.match(q, fallbackLang: lang);
        sw.stop();
        latenciesUs.add(sw.elapsedMicroseconds);

        if (res != null && res.intentId == expectedId) {
          intentMatches++;
          if (res.slots.length == expectedSlots.length &&
              expectedSlots.entries
                  .every((e) => res.slots[e.key] == e.value)) {
            exactSlotMatches++;
          } else {
            missedPositives.add(
              'SLOT MISMATCH "$q": expected $expectedSlots, got ${res.slots}',
            );
          }
        } else {
          missedPositives.add(
            'INTENT MISS "$q": expected $expectedId, got ${res?.intentId}',
          );
        }
      }

      var falsePositives = 0;
      final falsePositiveDetails = <String>[];
      for (final q in negatives) {
        final sw = Stopwatch()..start();
        final res = matcher.match(q, fallbackLang: 'en');
        sw.stop();
        latenciesUs.add(sw.elapsedMicroseconds);

        if (res != null) {
          falsePositives++;
          falsePositiveDetails.add('FALSE POSITIVE "$q" -> ${res.intentId}');
        }
      }

      latenciesUs.sort();
      final avgUs =
          latenciesUs.reduce((a, b) => a + b) / latenciesUs.length;
      final p95Us = _percentile(latenciesUs, 0.95);
      final recall = intentMatches / positives.length;
      final slotAcc = exactSlotMatches / positives.length;
      final fpRate = falsePositives / negatives.length;

      print('\n=== INTENT MATCHER BENCHMARK ===');
      print('Positive FAQ Recall:     ${(recall * 100).toStringAsFixed(1)}% ($intentMatches/${positives.length})');
      print('Exact Intent+Slot Match: ${(slotAcc * 100).toStringAsFixed(1)}% ($exactSlotMatches/${positives.length})');
      print('False-Positive Rate:     ${(fpRate * 100).toStringAsFixed(1)}% ($falsePositives/${negatives.length})');
      print('Latency (Avg / P95):     ${avgUs.toStringAsFixed(1)} us / ${p95Us.toStringAsFixed(1)} us');
      if (missedPositives.isNotEmpty) {
        print('Notes: ${missedPositives.join(' | ')}');
      }
      if (falsePositiveDetails.isNotEmpty) {
        print('Safety violations: ${falsePositiveDetails.join(' | ')}');
      }

      // Hard safety gate: NEVER serve a generic cached answer on personal/medical queries
      expect(falsePositives, 0, reason: falsePositiveDetails.join('\n'));
      expect(recall, greaterThanOrEqualTo(0.90), reason: missedPositives.join('\n'));
      expect(slotAcc, greaterThanOrEqualTo(0.85), reason: missedPositives.join('\n'));
      expect(p95Us, lessThan(2000)); // < 2ms
    });

    test('2. On-Device RAG: Hit@1, Hit@3, MRR@3, Small-Talk Noise & Latency', () {
      final positives = (golden['rag_positive'] as List).cast<Map<String, dynamic>>();
      final smallTalk = (golden['rag_negative_small_talk'] as List).cast<String>();

      var hitAt1 = 0;
      var hitAt3 = 0;
      var reciprocalRankSum = 0.0;
      final ragMisses = <String>[];
      final latenciesUs = <int>[];
      final blockTokens = <int>[];

      for (final item in positives) {
        final q = item['query'] as String;
        final expected = (item['expectedAnyOf'] as List).cast<String>().toSet();
        final rawCtx = item['context'] as Map<String, dynamic>?;
        final ctx = rawCtx == null
            ? null
            : RetrievalContext(
                sport: rawCtx['sport'] as String?,
                place: rawCtx['place'] as String?,
                limitations:
                    (rawCtx['limitations'] as List? ?? const []).cast<String>(),
              );

        final sw = Stopwatch()..start();
        final cards = retriever.retrieve(q, context: ctx, topK: 3);
        sw.stop();
        latenciesUs.add(sw.elapsedMicroseconds);
        blockTokens.add(_estimateTokens(retriever.formatPromptBlock(cards)));

        var matchedRank = 0;
        for (var i = 0; i < cards.length; i++) {
          if (expected.contains(cards[i].id)) {
            matchedRank = i + 1;
            break;
          }
        }

        if (matchedRank == 1) hitAt1++;
        if (matchedRank > 0) {
          hitAt3++;
          reciprocalRankSum += 1.0 / matchedRank;
        } else {
          ragMisses.add(
            'RAG MISS "$q": expected any of $expected, got ${cards.map((c) => c.id).toList()}',
          );
        }
      }

      var smallTalkNoise = 0;
      for (final q in smallTalk) {
        final cards = retriever.retrieve(q, topK: 3);
        if (cards.isNotEmpty) smallTalkNoise++;
      }

      latenciesUs.sort();
      blockTokens.sort();
      final avgUs = latenciesUs.reduce((a, b) => a + b) / latenciesUs.length;
      final p95Us = _percentile(latenciesUs, 0.95);
      final hit1Rate = hitAt1 / positives.length;
      final hit3Rate = hitAt3 / positives.length;
      final mrr3 = reciprocalRankSum / positives.length;
      final avgKbTokens =
          blockTokens.reduce((a, b) => a + b) / blockTokens.length;
      final maxKbTokens = blockTokens.last;

      print('\n=== ON-DEVICE RAG BENCHMARK ===');
      print('Hit@1 Accuracy:          ${(hit1Rate * 100).toStringAsFixed(1)}% ($hitAt1/${positives.length})');
      print('Hit@3 Recall:            ${(hit3Rate * 100).toStringAsFixed(1)}% ($hitAt3/${positives.length})');
      print('MRR@3:                   ${mrr3.toStringAsFixed(3)}');
      print('Small-Talk Noise Rate:   ${(smallTalkNoise / smallTalk.length * 100).toStringAsFixed(1)}% ($smallTalkNoise/${smallTalk.length})');
      print('Latency (Avg / P95):     ${avgUs.toStringAsFixed(1)} us / ${p95Us.toStringAsFixed(1)} us');
      print('KB Block Est. Tokens:    avg ${avgKbTokens.toStringAsFixed(0)} / max $maxKbTokens tokens');
      if (ragMisses.isNotEmpty) {
        print('RAG misses: ${ragMisses.join(' | ')}');
      }

      expect(smallTalkNoise, 0);
      expect(hit3Rate, greaterThanOrEqualTo(0.90), reason: ragMisses.join('\n'));
      expect(mrr3, greaterThanOrEqualTo(0.80));
      expect(p95Us, lessThan(3000)); // < 3ms
      expect(maxKbTokens, lessThan(260));
    });

    test('3. Token Budget & Telemetry Tracking', () async {
      // Check canonical prompt token footprint across all LLM intents
      final intentsRaw =
          File('assets/data/coach_intents.json').readAsStringSync();
      final catalog = CoachIntentCatalogDataSource().parseJson(intentsRaw);
      final promptSizes = <int>[];
      for (final intent in catalog.intents) {
        if (intent.prompt.isEmpty) continue;
        final fakeMatch = matcher.match('how much protein per kg', fallbackLang: 'en')!;
        final built = buildCanonicalPrompt(intent, fakeMatch);
        promptSizes.add(_estimateTokens(built));
      }
      promptSizes.sort();
      final avgCanonicalTokens =
          promptSizes.reduce((a, b) => a + b) / promptSizes.length;
      print('\n=== TOKEN BUDGET BENCHMARK ===');
      print('Canonical FAQ Prompt:    avg ${avgCanonicalTokens.toStringAsFixed(0)} / max ${promptSizes.last} est. tokens');
      expect(promptSizes.last, lessThan(120));

      // Verify runtime token & savings telemetry persistence
      final tempDir = await Directory.systemTemp.createTemp('ai_metrics_test_');
      try {
        Hive.init(tempDir.path);
        final cache = CoachCacheLocalDataSource();
        await cache.bumpStat('miss');
        await cache.recordTokenUsage(promptTokens: 310, outputTokens: 95);
        await cache.bumpStat('hit');
        await cache.recordTokensSaved(420);
        await cache.bumpStat('static');
        await cache.recordTokensSaved(420);

        final metrics = await cache.getMetrics();
        expect(metrics.geminiCalls, 1);
        expect(metrics.promptTokens, 310);
        expect(metrics.outputTokens, 95);
        expect(metrics.totalTokens, 405);
        expect(metrics.estimatedTokensSaved, 840);
        expect(metrics.zeroTokenRate, closeTo(2 / 3, 0.001));
      } finally {
        await Hive.close();
        if (tempDir.existsSync()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });
}
