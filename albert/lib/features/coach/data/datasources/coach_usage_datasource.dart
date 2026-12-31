import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

class CoachUsageDataSource {
  static const weeklyLimit = 3;
  static const resetDuration = Duration(days: 7);
  static const _devEmails = {'igorart1210@gmail.com'};
  static const _boxName = 'coachUsageBox';
  static const _key = 'usage';
  static const _planCacheKey = 'plan_cache';

  /// Pure helper evaluating whether a user profile's `plan` + optional
  /// `planExpiresAt` grants unlimited Coach chat access at [now].
  static bool isUnlimitedPlanActive({
    required Object? plan,
    required Object? planExpiresAt,
    required DateTime now,
  }) {
    if (plan != 'dev') return false;
    final expiry = _parseDate(planExpiresAt);
    if (expiry == null) return planExpiresAt == null;
    return now.isBefore(expiry);
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) return DateTime.tryParse(raw);
    return null;
  }

  Future<void> _cachePlan({
    required String uid,
    required Object? plan,
    required Object? planExpiresAt,
  }) async {
    final box = await _openBox();
    final expiry = _parseDate(planExpiresAt);
    await box.put(_planCacheKey, <String, dynamic>{
      'uid': uid,
      'plan': plan is String ? plan : null,
      'planExpiresAt': expiry?.toUtc().toIso8601String(),
    });
  }

  Future<bool> _readCachedUnlimited(String uid) async {
    final box = await _openBox();
    final raw = box.get(_planCacheKey);
    if (raw is! Map || raw['uid'] != uid) return false;
    return isUnlimitedPlanActive(
      plan: raw['plan'],
      planExpiresAt: raw['planExpiresAt'],
      now: _now(),
    );
  }

  CoachUsageDataSource({
    DateTime Function()? now,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    bool enableRemote = true,
  })  : _now = now ?? DateTime.now,
        _firestore = firestore,
        _auth = auth,
        _enableRemote = enableRemote;

  final DateTime Function() _now;
  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;
  final bool _enableRemote;

  Future<Box> _openBox() async =>
      Hive.isBoxOpen(_boxName) ? Hive.box(_boxName) : await Hive.openBox(_boxName);

  DocumentReference<Map<String, dynamic>>? get _usageDoc {
    if (!_enableRemote) return null;
    final uid = (_auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null) return null;
    return (_firestore ?? FirebaseFirestore.instance)
        .collection('users')
        .doc(uid)
        .collection('coach')
        .doc('usage');
  }

  Future<({int count, DateTime? windowStart})> _readState() async {
    final box = await _openBox();
    var raw = box.get(_key);

    final doc = _usageDoc;
    if (doc != null) {
      try {
        final snap = await doc.get();
        if (snap.exists && snap.data() != null) {
          raw = snap.data()!;
          await box.put(_key, raw);
        }
      } catch (e) {
        debugPrint('CoachUsageDataSource read remote error: $e');
      }
    }

    if (raw is! Map) return (count: 0, windowStart: null);
    final count = (raw['weeklyCount'] as num?)?.toInt() ?? 0;
    final start = DateTime.tryParse(raw['windowStartAt'] as String? ?? '');
    if (start == null || _now().difference(start) >= resetDuration) {
      return (count: 0, windowStart: null);
    }
    return (count: count, windowStart: start);
  }

  Future<bool> _isDevUser() async {
    if (!_enableRemote) return false;
    final user = (_auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) return false;
    if (user.email != null && _devEmails.contains(user.email!.toLowerCase())) {
      return true;
    }
    try {
      final snap = await (_firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(user.uid)
          .get();
      final data = snap.data();
      final plan = data?['plan'];
      final expiresAt = data?['planExpiresAt'];
      await _cachePlan(uid: user.uid, plan: plan, planExpiresAt: expiresAt);
      return isUnlimitedPlanActive(
        plan: plan,
        planExpiresAt: expiresAt,
        now: _now(),
      );
    } catch (_) {
      return _readCachedUnlimited(user.uid);
    }
  }

  Future<({bool allowed, int remaining, Duration? resetsIn, bool isUnlimited})>
      checkQuota() async {
    if (await _isDevUser()) {
      return (
        allowed: true,
        remaining: weeklyLimit,
        resetsIn: null,
        isUnlimited: true,
      );
    }
    final state = await _readState();
    final remaining = (weeklyLimit - state.count).clamp(0, weeklyLimit);
    final resetsIn = state.windowStart == null
        ? null
        : resetDuration - _now().difference(state.windowStart!);
    return (
      allowed: state.count < weeklyLimit,
      remaining: remaining,
      resetsIn: resetsIn,
      isUnlimited: false,
    );
  }

  Future<void> recordQuestion() async {
    if (await _isDevUser()) return;
    final state = await _readState();
    final newCount = state.count + 1;
    final newStart = state.windowStart ?? _now();

    final data = <String, dynamic>{
      'weeklyCount': newCount,
      'windowStartAt': newStart.toIso8601String(),
    };

    final box = await _openBox();
    await box.put(_key, data);

    final doc = _usageDoc;
    if (doc != null) {
      try {
        await doc.set(data);
      } catch (e) {
        debugPrint('CoachUsageDataSource write remote error: $e');
      }
    }
  }
}
