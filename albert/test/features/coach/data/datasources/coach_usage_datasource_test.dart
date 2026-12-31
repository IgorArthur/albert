import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_usage_datasource.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  late Directory tempDir;
  late DateTime fakeNow;
  late CoachUsageDataSource usage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('coach_usage_test_');
    Hive.init(tempDir.path);
    fakeNow = DateTime(2026, 12, 9, 14, 0);
    usage = CoachUsageDataSource(
      now: () => fakeNow,
      enableRemote: false,
    );
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('allows 3 questions, blocks 4th, and resets 7 days after first question',
      () async {
    var q = await usage.checkQuota();
    expect(q.allowed, isTrue);
    expect(q.remaining, 3);
    expect(q.resetsIn, isNull);

    // Day 0: 1st question starts the 7-day clock
    await usage.recordQuestion();
    q = await usage.checkQuota();
    expect(q.allowed, isTrue);
    expect(q.remaining, 2);

    // Day 2: 2nd and 3rd questions
    fakeNow = fakeNow.add(const Duration(days: 2));
    await usage.recordQuestion();
    await usage.recordQuestion();

    q = await usage.checkQuota();
    expect(q.allowed, isFalse);
    expect(q.remaining, 0);
    expect(q.resetsIn, const Duration(days: 5));

    // Day 7 (since 1st question): resets
    fakeNow = fakeNow.add(const Duration(days: 5));
    q = await usage.checkQuota();
    expect(q.allowed, isTrue);
    expect(q.remaining, 3);
    expect(q.resetsIn, isNull);
  });

  group('CoachUsageDataSource.isUnlimitedPlanActive', () {
    test('allows permanent dev plan when planExpiresAt is null', () {
      expect(
        CoachUsageDataSource.isUnlimitedPlanActive(
          plan: 'dev',
          planExpiresAt: null,
          now: fakeNow,
        ),
        isTrue,
      );
    });

    test('allows dev plan before ISO or Timestamp expiration', () {
      final future = fakeNow.add(const Duration(days: 10));
      expect(
        CoachUsageDataSource.isUnlimitedPlanActive(
          plan: 'dev',
          planExpiresAt: future.toIso8601String(),
          now: fakeNow,
        ),
        isTrue,
      );
      expect(
        CoachUsageDataSource.isUnlimitedPlanActive(
          plan: 'dev',
          planExpiresAt: Timestamp.fromDate(future),
          now: fakeNow,
        ),
        isTrue,
      );
    });

    test('denies expired dev plan, free plan, and malformed expiration', () {
      final past = fakeNow.subtract(const Duration(seconds: 1));
      expect(
        CoachUsageDataSource.isUnlimitedPlanActive(
          plan: 'dev',
          planExpiresAt: past.toIso8601String(),
          now: fakeNow,
        ),
        isFalse,
      );
      expect(
        CoachUsageDataSource.isUnlimitedPlanActive(
          plan: 'dev',
          planExpiresAt: 'not-a-date',
          now: fakeNow,
        ),
        isFalse,
      );
      expect(
        CoachUsageDataSource.isUnlimitedPlanActive(
          plan: 'free',
          planExpiresAt: null,
          now: fakeNow,
        ),
        isFalse,
      );
      expect(
        CoachUsageDataSource.isUnlimitedPlanActive(
          plan: null,
          planExpiresAt: null,
          now: fakeNow,
        ),
        isFalse,
      );
    });
  });

  group('CoachUsageDataSource.mergeUsageStates', () {
    test('keeps higher local count when remote snapshot is stale', () {
      final start = fakeNow.subtract(const Duration(days: 1)).toIso8601String();
      final merged = CoachUsageDataSource.mergeUsageStates(
        localRaw: {'weeklyCount': 3, 'windowStartAt': start},
        remoteRaw: {'weeklyCount': 2, 'windowStartAt': start},
        now: fakeNow,
      );
      expect(merged.count, 3);
      expect(merged.windowStart, DateTime.parse(start));
    });

    test('adopts higher remote count (e.g. used on another device or reinstalled)', () {
      final start = fakeNow.subtract(const Duration(days: 2)).toIso8601String();
      final merged = CoachUsageDataSource.mergeUsageStates(
        localRaw: {'weeklyCount': 1, 'windowStartAt': start},
        remoteRaw: {'weeklyCount': 3, 'windowStartAt': start},
        now: fakeNow,
      );
      expect(merged.count, 3);
    });

    test('ignores expired windows from either side', () {
      final expired = fakeNow.subtract(const Duration(days: 8)).toIso8601String();
      final active = fakeNow.subtract(const Duration(days: 1)).toIso8601String();
      final merged = CoachUsageDataSource.mergeUsageStates(
        localRaw: {'weeklyCount': 3, 'windowStartAt': expired},
        remoteRaw: {'weeklyCount': 1, 'windowStartAt': active},
        now: fakeNow,
      );
      expect(merged.count, 1);
      expect(merged.windowStart, DateTime.parse(active));
    });
  });
}
