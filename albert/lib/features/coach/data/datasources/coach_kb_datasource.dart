import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../domain/entities/knowledge_card.dart';
import '../../domain/services/text_normalizer.dart';

class CoachKbDataSource {
  static const defaultAssetPath = 'assets/data/coach_kb.json';
  static const _cacheBoxName = 'coachKbCache';
  static const _cachedJsonKey = 'remoteJson';
  static const _lastCheckedKey = 'lastCheckedAt';
  static const _refreshInterval = Duration(days: 7);

  CoachKbDataSource({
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

  Future<Box> _openBox() async => Hive.isBoxOpen(_cacheBoxName)
      ? Hive.box(_cacheBoxName)
      : await Hive.openBox(_cacheBoxName);

  Future<KnowledgeBase> loadFromAsset([
    String path = defaultAssetPath,
  ]) async {
    final rawJson = await rootBundle.loadString(path);
    return parseJson(rawJson);
  }

  /// Loads the bundled KB and overlays a newer Firestore `coach_kb/current`
  /// snapshot (cached in Hive for 7 days) when signed in.
  Future<KnowledgeBase> load([String assetPath = defaultAssetPath]) async {
    final bundled = await loadFromAsset(assetPath);
    try {
      final box = await _openBox();
      var cachedRaw = box.get(_cachedJsonKey) as String?;
      final lastChecked =
          DateTime.tryParse(box.get(_lastCheckedKey) as String? ?? '');
      final dueForCheck = lastChecked == null ||
          _now().difference(lastChecked) >= _refreshInterval;

      if (_enableRemote &&
          dueForCheck &&
          (_auth ?? FirebaseAuth.instance).currentUser != null) {
        try {
          final snap = await (_firestore ?? FirebaseFirestore.instance)
              .collection('coach_kb')
              .doc('current')
              .get();
          await box.put(_lastCheckedKey, _now().toIso8601String());
          if (snap.exists && snap.data() != null) {
            cachedRaw = jsonEncode(snap.data());
            await box.put(_cachedJsonKey, cachedRaw);
          }
        } catch (e) {
          debugPrint('CoachKbDataSource optional remote sync skipped: $e');
        }
      }

      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final remoteKb = parseJson(cachedRaw);
        if (remoteKb.version >= bundled.version && remoteKb.cards.isNotEmpty) {
          return remoteKb;
        }
      }
    } catch (e) {
      debugPrint('CoachKbDataSource cache overlay fallback: $e');
    }
    return bundled;
  }

  KnowledgeBase parseJson(String rawJson) {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    final version = (map['version'] as num?)?.toInt() ?? 1;
    final rawCards = map['cards'] as List? ?? const [];

    final cards = rawCards.whereType<Map>().map((raw) {
      final m = Map<String, dynamic>.from(raw);
      final catStr = (m['category'] as String? ?? 'exercise').toLowerCase();
      final category = switch (catStr) {
        'sport' => KnowledgeCategory.sport,
        'nutrition' => KnowledgeCategory.nutrition,
        _ => KnowledgeCategory.exercise,
      };

      final title = (m['title'] as String? ?? '').trim();
      final tags = (m['tags'] as List? ?? const [])
          .map((t) => normalizePhrase(t.toString()))
          .where((s) => s.isNotEmpty)
          .toList();

      final equipment = (m['equipment'] as List? ?? const [])
          .map((e) => e.toString().trim().toLowerCase())
          .where((s) => s.isNotEmpty)
          .toList();

      final contraindications = (m['contraindications'] as List? ?? const [])
          .map((e) => normalizePhrase(e.toString()).replaceAll(' ', '_'))
          .where((s) => s.isNotEmpty)
          .toList();

      final safeFor = (m['safeFor'] as List? ?? const [])
          .map((e) => normalizePhrase(e.toString()).replaceAll(' ', '_'))
          .where((s) => s.isNotEmpty)
          .toList();

      return KnowledgeCard(
        id: m['id'] as String,
        category: category,
        title: title,
        normalizedTitle: normalizePhrase(title),
        tags: tags,
        snippet: (m['snippet'] as String? ?? '').trim(),
        pattern: m['pattern'] as String?,
        equipment: equipment,
        contraindications: contraindications,
        safeFor: safeFor,
      );
    }).toList();

    return KnowledgeBase(version: version, cards: cards);
  }
}
