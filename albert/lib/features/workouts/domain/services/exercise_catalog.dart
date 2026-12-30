import 'dart:convert';
import 'dart:ui';

import 'package:diacritic/diacritic.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:get/get.dart';

import '../../data/hive/exercise.dart';

/// Canonical muscle group identifiers used in `exercise_catalog.json` and UI filters.
const List<String> kCanonicalMuscleGroups = <String>[
  'chest',
  'back',
  'legs',
  'shoulders',
  'arms',
  'core',
  'glutes',
  'cardio',
];

/// Canonical equipment identifiers for the optional equipment dropdown.
const List<String> kCanonicalEquipment = <String>[
  'barbell',
  'dumbbell',
  'cable',
  'machine',
  'bodyweight',
  'other',
];

/// Maps raw catalog equipment strings (e.g. `cardio_machine`) to [kCanonicalEquipment].
String normalizeEquipmentKey(String? raw) {
  final value = (raw ?? '').trim().toLowerCase();
  if (value.isEmpty) return '';
  if (value == 'cardio_machine') return 'machine';
  if (kCanonicalEquipment.contains(value)) return value;
  return 'other';
}

/// Immutable catalog entry loaded from `assets/data/exercise_catalog.json`.
class ExerciseCatalogEntry {
  const ExerciseCatalogEntry({
    required this.id,
    required this.namePt,
    required this.nameEn,
    required this.muscleGroup,
    required this.equipment,
    this.imageUrl,
    this.videoUrl,
  });

  factory ExerciseCatalogEntry.fromJson(Map<String, dynamic> json) {
    final nameMap = json['name'] as Map<String, dynamic>? ?? const {};
    return ExerciseCatalogEntry(
      id: (json['id'] as String? ?? '').trim(),
      namePt: (nameMap['pt'] as String? ?? '').trim(),
      nameEn: (nameMap['en'] as String? ?? '').trim(),
      muscleGroup: (json['muscleGroup'] as String? ?? '').trim(),
      equipment: (json['equipment'] as String? ?? '').trim(),
      imageUrl: json['imageUrl'] as String?,
      videoUrl: json['videoUrl'] as String?,
    );
  }

  final String id;
  final String namePt;
  final String nameEn;
  final String muscleGroup;
  final String equipment;
  final String? imageUrl;
  final String? videoUrl;

  /// Resolves the localized name for [locale] (`pt` for `pt_*`, otherwise `en`).
  String localizedName([Locale? locale]) {
    final active = locale ?? Get.locale;
    final isPt = active?.languageCode.toLowerCase() == 'pt';
    if (isPt) {
      return namePt.isNotEmpty ? namePt : nameEn;
    }
    return nameEn.isNotEmpty ? nameEn : namePt;
  }

  /// Normalized searchable tokens for diacritic-insensitive bilingual matching.
  bool matchesQuery(String normalizedQuery) {
    if (normalizedQuery.isEmpty) return true;
    final ptNorm = ExerciseCatalog.normalize(namePt);
    final enNorm = ExerciseCatalog.normalize(nameEn);
    return ptNorm.contains(normalizedQuery) || enNorm.contains(normalizedQuery);
  }

  /// True when [normalizedQuery] is an exact match for either `pt` or `en` name.
  bool isExactMatch(String normalizedQuery) {
    if (normalizedQuery.isEmpty) return false;
    return ExerciseCatalog.normalize(namePt) == normalizedQuery ||
        ExerciseCatalog.normalize(nameEn) == normalizedQuery;
  }
}

/// Loads and queries the versioned bilingual exercise catalog.
class ExerciseCatalog {
  ExerciseCatalog._({
    required this.version,
    required List<ExerciseCatalogEntry> entries,
  })  : _entries = List.unmodifiable(entries),
        _byId = {for (final e in entries) e.id: e};

  /// Empty fallback catalog before asset load completes.
  ExerciseCatalog.empty()
      : version = 0,
        _entries = const [],
        _byId = const {};

  static const String assetPath = 'assets/data/exercise_catalog.json';

  static ExerciseCatalog _instance = ExerciseCatalog.empty();

  /// Shared singleton catalog instance; populated via [ensureLoaded].
  static ExerciseCatalog get instance => _instance;

  /// Overrides the singleton instance (primarily for tests).
  static void setInstanceForTest(ExerciseCatalog catalog) {
    _instance = catalog;
  }

  /// Normalizes text for diacritic-insensitive, case-insensitive matching.
  static String normalize(String value) =>
      removeDiacritics(value).toLowerCase().trim();

  /// Loads and parses [assetPath] once, returning the cached instance thereafter.
  static Future<ExerciseCatalog> ensureLoaded() async {
    if (_instance._entries.isNotEmpty) return _instance;
    try {
      final raw = await rootBundle.loadString(assetPath);
      _instance = ExerciseCatalog.fromJsonString(raw);
    } catch (_) {
      // Keep empty catalog if asset bundle is unavailable in isolated unit tests.
    }
    return _instance;
  }

  factory ExerciseCatalog.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final version = (decoded['version'] as num?)?.toInt() ?? 1;
    final rawList = decoded['exercises'] as List<dynamic>? ?? const [];
    final entries = rawList
        .whereType<Map>()
        .map((e) => ExerciseCatalogEntry.fromJson(Map<String, dynamic>.from(e)))
        .where((e) => e.id.isNotEmpty && kCanonicalMuscleGroups.contains(e.muscleGroup))
        .toList();
    return ExerciseCatalog._(version: version, entries: entries);
  }

  final int version;
  final List<ExerciseCatalogEntry> _entries;
  final Map<String, ExerciseCatalogEntry> _byId;

  List<ExerciseCatalogEntry> get entries => _entries;

  ExerciseCatalogEntry? byId(String? id) {
    if (id == null || id.isEmpty) return null;
    return _byId[id];
  }

  /// Finds an entry whose `pt` or `en` name matches [name] exactly
  /// (case-insensitive and diacritic-insensitive).
  ExerciseCatalogEntry? byExactName(String name) {
    final normalized = normalize(name);
    if (normalized.isEmpty) return null;
    for (final entry in _entries) {
      if (entry.isExactMatch(normalized)) return entry;
    }
    return null;
  }

  List<ExerciseCatalogEntry> byMuscleGroup(String muscleGroup) {
    return _entries.where((e) => e.muscleGroup == muscleGroup).toList();
  }

  /// Searches within [muscleGroup] across both `pt` and `en` names,
  /// ignoring case and diacritics. Optionally filters by canonical [equipment].
  List<ExerciseCatalogEntry> search({
    required String muscleGroup,
    required String query,
    String? equipment,
  }) {
    final normalized = normalize(query);
    final eqFilter =
        (equipment != null && equipment.trim().isNotEmpty) ? equipment.trim() : null;
    final groupEntries = byMuscleGroup(muscleGroup).where((e) {
      if (eqFilter == null) return true;
      return normalizeEquipmentKey(e.equipment) == eqFilter;
    });
    if (normalized.isEmpty) return groupEntries.toList();
    return groupEntries.where((e) => e.matchesQuery(normalized)).toList();
  }

  /// Returns true if [query] matches any entry in [muscleGroup] exactly
  /// (case-insensitive & diacritic-insensitive in either `pt` or `en`).
  bool hasExactMatch({
    required String muscleGroup,
    required String query,
  }) {
    final normalized = normalize(query);
    if (normalized.isEmpty) return false;
    return byMuscleGroup(muscleGroup).any((e) => e.isExactMatch(normalized));
  }

  /// Resolves the display name of an [Exercise] dynamically using [catalogId]
  /// and the active [locale], falling back to `exercise.name` when absent or unknown.
  String resolveExerciseName(Exercise exercise, {Locale? locale}) {
    return resolveDisplayName(
      catalogId: exercise.catalogId,
      fallbackName: exercise.name,
      locale: locale,
    );
  }

  String resolveDisplayName({
    required String? catalogId,
    required String fallbackName,
    Locale? locale,
  }) {
    final entry = byId(catalogId);
    if (entry != null) {
      return entry.localizedName(locale);
    }
    return fallbackName;
  }
}
