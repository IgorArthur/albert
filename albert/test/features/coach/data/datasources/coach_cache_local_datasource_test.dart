import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_cache_local_datasource.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Directory tempDir;
  late DateTime fakeNow;
  late CoachCacheLocalDataSource cache;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('coach_cache_test_');
    Hive.init(tempDir.path);
    fakeNow = DateTime(2026, 12, 9, 12, 0);
    cache = CoachCacheLocalDataSource(now: () => fakeNow);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('TTL expiry deletes entry and returns null', () async {
    await cache.putFaq('v1|en|protein_intake|', 'Eat 1.6-2.2g/kg',
        intentId: 'protein_intake');
    expect(
      await cache.getFaq('v1|en|protein_intake|', ttl: const Duration(days: 60)),
      equals('Eat 1.6-2.2g/kg'),
    );

    fakeNow = fakeNow.add(const Duration(days: 61));
    expect(
      await cache.getFaq('v1|en|protein_intake|', ttl: const Duration(days: 60)),
      isNull,
    );
  });

  test('LRU eviction removes oldest lastHitAt when exceeding cap', () async {
    await cache.putFaq('v1|en|a|', 'A', intentId: 'a', maxEntries: 2);
    fakeNow = fakeNow.add(const Duration(minutes: 1));
    await cache.putFaq('v1|en|b|', 'B', intentId: 'b', maxEntries: 2);
    fakeNow = fakeNow.add(const Duration(minutes: 1));
    // Touch 'a' so 'b' becomes oldest
    await cache.getFaq('v1|en|a|', ttl: const Duration(days: 60));
    fakeNow = fakeNow.add(const Duration(minutes: 1));
    await cache.putFaq('v1|en|c|', 'C', intentId: 'c', maxEntries: 2);

    expect(await cache.getFaq('v1|en|a|', ttl: const Duration(days: 60)), 'A');
    expect(await cache.getFaq('v1|en|b|', ttl: const Duration(days: 60)), isNull);
    expect(await cache.getFaq('v1|en|c|', ttl: const Duration(days: 60)), 'C');
  });

  test('initAndPurgeVersion deletes keys from older catalog versions', () async {
    await cache.putFaq('v1|en|a|', 'Old', intentId: 'a');
    await cache.putFaq('v2|en|a|', 'New', intentId: 'a');

    await cache.initAndPurgeVersion(2);

    expect(await cache.getFaq('v1|en|a|', ttl: const Duration(days: 60)), isNull);
    expect(await cache.getFaq('v2|en|a|', ttl: const Duration(days: 60)), 'New');
  });

  test('eval cache replaces stale key for same sessionId', () async {
    await cache.putEval('s1', 's1|100', 'Eval 1');
    await cache.putEval('s1', 's1|200', 'Eval 2');

    expect(await cache.getEval('s1|100'), isNull);
    expect(await cache.getEval('s1|200'), equals('Eval 2'));
  });
}
