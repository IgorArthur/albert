import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../domain/services/text_normalizer.dart';

class CoachAiMetrics {
  const CoachAiMetrics({
    required this.hits,
    required this.misses,
    required this.staticAnswers,
    required this.unmatched,
    required this.geminiCalls,
    required this.promptTokens,
    required this.outputTokens,
    required this.estimatedTokensSaved,
  });

  final int hits;
  final int misses;
  final int staticAnswers;
  final int unmatched;
  final int geminiCalls;
  final int promptTokens;
  final int outputTokens;
  final int estimatedTokensSaved;

  int get totalTokens => promptTokens + outputTokens;
  int get totalQueries => hits + misses + staticAnswers + unmatched;
  double get zeroTokenRate =>
      totalQueries == 0 ? 0.0 : (hits + staticAnswers) / totalQueries;
}

class CoachCacheLocalDataSource {
  static const faqBoxName = 'coachFaqCache';
  static const evalBoxName = 'coachEvalCache';
  static const statsBoxName = 'coachCacheStats';
  static const unmatchedBoxName = 'coachUnmatched';

  static const maxFaqEntries = 150;
  static const maxEvalEntries = 100;
  static const maxUnmatchedEntries = 100;

  CoachCacheLocalDataSource({
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  Future<Box> _openBox(String name) async =>
      Hive.isBoxOpen(name) ? Hive.box(name) : await Hive.openBox(name);

  Future<void> initAndPurgeVersion(int currentVersion) async {
    final faqBox = await _openBox(faqBoxName);
    await _openBox(evalBoxName);
    await _openBox(statsBoxName);
    await _openBox(unmatchedBoxName);

    final prefix = 'v$currentVersion|';
    final staleKeys = faqBox.keys
        .where((k) => k is String && !k.startsWith(prefix))
        .toList();
    if (staleKeys.isNotEmpty) {
      await faqBox.deleteAll(staleKeys);
    }
  }

  Future<String?> getFaq(String key, {required Duration ttl}) async {
    final box = await _openBox(faqBoxName);
    final raw = box.get(key);
    if (raw is! Map) return null;

    final savedAt = DateTime.tryParse(raw['savedAt'] as String? ?? '');
    if (savedAt == null || _now().difference(savedAt) > ttl) {
      await box.delete(key);
      return null;
    }

    final answer = raw['answer'] as String?;
    if (answer == null || answer.isEmpty) {
      await box.delete(key);
      return null;
    }

    await box.put(key, {
      ...raw,
      'lastHitAt': _now().toIso8601String(),
      'hits': ((raw['hits'] as num?)?.toInt() ?? 0) + 1,
    });
    return answer;
  }

  Future<void> putFaq(
    String key,
    String answer, {
    required String intentId,
    int maxEntries = maxFaqEntries,
  }) async {
    if (answer.trim().isEmpty) return;
    final box = await _openBox(faqBoxName);
    final nowIso = _now().toIso8601String();
    await box.put(key, {
      'answer': answer,
      'savedAt': nowIso,
      'lastHitAt': nowIso,
      'hits': 0,
      'intentId': intentId,
    });
    await _evictLruIfNeeded(box, maxEntries);
  }

  Future<String?> getEval(String key) async {
    final box = await _openBox(evalBoxName);
    final raw = box.get(key);
    if (raw is! Map) return null;
    final text = raw['text'] as String?;
    if (text == null || text.isEmpty) return null;

    await box.put(key, {
      ...raw,
      'lastHitAt': _now().toIso8601String(),
    });
    return text;
  }

  Future<void> putEval(
    String sessionId,
    String key,
    String text, {
    int maxEntries = maxEvalEntries,
  }) async {
    if (text.trim().isEmpty) return;
    final box = await _openBox(evalBoxName);
    final staleKeys = box.keys
        .where((k) => k is String && k.startsWith('$sessionId|') && k != key)
        .toList();
    if (staleKeys.isNotEmpty) {
      await box.deleteAll(staleKeys);
    }

    final nowIso = _now().toIso8601String();
    await box.put(key, {
      'text': text,
      'savedAt': nowIso,
      'lastHitAt': nowIso,
    });
    await _evictLruIfNeeded(box, maxEntries);
  }

  Future<void> bumpStat(String name) async {
    final box = await _openBox(statsBoxName);
    final current = (box.get(name) as num?)?.toInt() ?? 0;
    await box.put(name, current + 1);
  }

  Future<int> getStat(String name) async {
    final box = await _openBox(statsBoxName);
    return (box.get(name) as num?)?.toInt() ?? 0;
  }

  Future<void> recordTokenUsage({
    required int promptTokens,
    required int outputTokens,
  }) async {
    final box = await _openBox(statsBoxName);
    final prevCalls = (box.get('geminiCalls') as num?)?.toInt() ?? 0;
    final prevIn = (box.get('promptTokens') as num?)?.toInt() ?? 0;
    final prevOut = (box.get('outputTokens') as num?)?.toInt() ?? 0;
    await box.putAll({
      'geminiCalls': prevCalls + 1,
      'promptTokens': prevIn + (promptTokens < 0 ? 0 : promptTokens),
      'outputTokens': prevOut + (outputTokens < 0 ? 0 : outputTokens),
    });
  }

  Future<void> recordTokensSaved(int estimatedTokens) async {
    if (estimatedTokens <= 0) return;
    final box = await _openBox(statsBoxName);
    final prev = (box.get('estimatedTokensSaved') as num?)?.toInt() ?? 0;
    await box.put('estimatedTokensSaved', prev + estimatedTokens);
  }

  Future<CoachAiMetrics> getMetrics() async {
    final box = await _openBox(statsBoxName);
    int read(String k) => (box.get(k) as num?)?.toInt() ?? 0;
    return CoachAiMetrics(
      hits: read('hit'),
      misses: read('miss'),
      staticAnswers: read('static'),
      unmatched: read('unmatched'),
      geminiCalls: read('geminiCalls'),
      promptTokens: read('promptTokens'),
      outputTokens: read('outputTokens'),
      estimatedTokensSaved: read('estimatedTokensSaved'),
    );
  }

  Future<void> recordUnmatched(String rawText) async {
    final normalized = normalizePhrase(rawText);
    if (normalized.isEmpty) return;
    final box = await _openBox(unmatchedBoxName);
    final current = (box.get(normalized) as num?)?.toInt() ?? 0;
    await box.put(normalized, current + 1);

    if (box.length > maxUnmatchedEntries) {
      final entries = box.toMap().entries.toList()
        ..sort((a, b) => ((a.value as num?) ?? 0).compareTo((b.value as num?) ?? 0));
      final toRemove = entries.length - maxUnmatchedEntries;
      for (var i = 0; i < toRemove; i++) {
        await box.delete(entries[i].key);
      }
    }
  }

  Future<List<MapEntry<String, int>>> topUnmatched({int limit = 20}) async {
    final box = await _openBox(unmatchedBoxName);
    final entries = box
        .toMap()
        .entries
        .map((e) => MapEntry(e.key.toString(), (e.value as num?)?.toInt() ?? 0))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).toList();
  }

  Future<void> debugPrintTopUnmatched() async {
    if (!kDebugMode) return;
    final top = await topUnmatched();
    debugPrint('CoachCache top unmatched (${top.length}): $top');
  }

  Future<void> clearAll() async {
    for (final name in [faqBoxName, evalBoxName, statsBoxName, unmatchedBoxName]) {
      final box = await _openBox(name);
      await box.clear();
    }
  }

  Future<void> _evictLruIfNeeded(Box box, int maxEntries) async {
    if (box.length <= maxEntries) return;
    final entries = box.toMap().entries.map((e) {
      final map = e.value is Map ? e.value as Map : const {};
      final lastHit =
          DateTime.tryParse(map['lastHitAt'] as String? ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
      return (key: e.key, lastHit: lastHit);
    }).toList()
      ..sort((a, b) => a.lastHit.compareTo(b.lastHit));

    final toRemove = entries.length - maxEntries;
    for (var i = 0; i < toRemove; i++) {
      await box.delete(entries[i].key);
    }
  }
}
