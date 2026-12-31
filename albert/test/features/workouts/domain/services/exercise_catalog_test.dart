import 'dart:ui';

import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExerciseCatalog', () {
    late ExerciseCatalog catalog;

    setUpAll(() async {
      catalog = await ExerciseCatalog.ensureLoaded();
    });

    test('loads versioned asset with all 8 canonical muscle groups', () {
      expect(catalog.version, greaterThanOrEqualTo(1));
      expect(catalog.entries, isNotEmpty);
      for (final group in kCanonicalMuscleGroups) {
        final groupEntries = catalog.byMuscleGroup(group);
        expect(groupEntries, isNotEmpty, reason: 'Missing entries for $group');
        for (final entry in groupEntries) {
          expect(entry.id, isNotEmpty);
          expect(entry.namePt, isNotEmpty);
          expect(entry.nameEn, isNotEmpty);
          expect(entry.equipment, isNotEmpty);
        }
      }
    });

    test('filters by muscleGroup and matches diacritic-insensitively across pt and en', () {
      final armsMatches = catalog.search(muscleGroup: 'arms', query: 'triceps');
      expect(
        armsMatches.any((e) => e.id == 'arms_cable_tricep_pushdown'),
        isTrue,
      );

      final chestMatches = catalog.search(muscleGroup: 'chest', query: 'supino');
      expect(
        chestMatches.any((e) => e.id == 'chest_barbell_bench_press'),
        isTrue,
      );

      // Should not leak chest exercises when filtering by legs
      final legsSupino = catalog.search(muscleGroup: 'legs', query: 'supino');
      expect(legsSupino, isEmpty);
    });

    test('resolves catalog-backed exercise names dynamically by locale and falls back for custom/legacy', () {
      final catalogEx = Exercise(
        name: 'Supino reto com barra',
        sets: 3,
        reps: 10,
        kg: 60,
        catalogId: 'chest_barbell_bench_press',
        muscleGroup: 'chest',
      );
      expect(
        catalog.resolveExerciseName(catalogEx, locale: const Locale('pt', 'BR')),
        'Supino reto com barra',
      );
      expect(
        catalog.resolveExerciseName(catalogEx, locale: const Locale('en', 'US')),
        'Barbell bench press',
      );

      final customEx = Exercise(
        name: 'My Custom Press',
        sets: 3,
        reps: 10,
        kg: 20,
        isCustom: true,
      );
      expect(
        catalog.resolveExerciseName(customEx, locale: const Locale('pt', 'BR')),
        'My Custom Press',
      );
    });
  });

  group('Non-destructive Exercise serialization', () {
    test('Exercise.fromMap safely deserializes legacy Firestore maps without fields 5..9', () {
      final legacy = Exercise.fromMap({
        'name': 'Bench Press',
        'sets': 4,
        'reps': 8,
        'kg': 80,
        'bisetWith': 1,
      });
      expect(legacy.name, 'Bench Press');
      expect(legacy.sets, 4);
      expect(legacy.reps, 8);
      expect(legacy.kg, 80.0);
      expect(legacy.bisetWith, 1);
      expect(legacy.catalogId, isNull);
      expect(legacy.muscleGroup, isNull);
      expect(legacy.imageUrl, isNull);
      expect(legacy.videoUrl, isNull);
      expect(legacy.isCustom, isFalse);
    });

    test('ExerciseAdapter safely reads legacy 5-field Hive binary records and round-trips v2 fields', () async {
      final dir = await TestWidgetsFlutterBinding.ensureInitialized()
          .runAsync(() async => '/tmp/albert_hive_ex_test_${DateTime.now().microsecondsSinceEpoch}');
      Hive.init(dir!);
      if (!Hive.isAdapterRegistered(1)) {
        Hive.registerAdapter(ExerciseAdapter());
      }
      final box = await Hive.openBox<Exercise>('legacy_ex_test');
      final v2 = Exercise(
        name: 'Barbell bench press',
        sets: 4,
        reps: 10,
        kg: 70,
        catalogId: 'chest_barbell_bench_press',
        muscleGroup: 'chest',
        isCustom: false,
      );
      await box.put('v2', v2);
      final readV2 = box.get('v2')!;
      expect(readV2.catalogId, 'chest_barbell_bench_press');
      expect(readV2.muscleGroup, 'chest');
      expect(readV2.isCustom, isFalse);

      // Simulate legacy 5-field binary payload (HiveField 0..4 only)
      final legacyRead = ExerciseAdapter().read(
        _FakeLegacyBinaryReader(const [
          5, // numOfFields
          0, 'Legacy Squat',
          1, 3,
          2, 12,
          3, 50.0,
          4, null,
        ]),
      );
      expect(legacyRead.name, 'Legacy Squat');
      expect(legacyRead.sets, 3);
      expect(legacyRead.reps, 12);
      expect(legacyRead.kg, 50.0);
      expect(legacyRead.catalogId, isNull);
      expect(legacyRead.muscleGroup, isNull);
      expect(legacyRead.imageUrl, isNull);
      expect(legacyRead.videoUrl, isNull);
      expect(legacyRead.isCustom, isFalse);

      await box.deleteFromDisk();
    });

    test('resolveToExercise hydrates catalog matches and keeps valid non-catalog drills custom', () {
      final matched = ExerciseCatalog.instance.resolveToExercise(
        name: 'Supino reto com barra',
        sets: 4,
        reps: 8,
        kg: 80,
      );
      expect(matched.catalogId, 'chest_barbell_bench_press');
      expect(matched.muscleGroup, 'chest');
      expect(matched.equipment, 'barbell');
      expect(matched.isCustom, isFalse);

      final rehabSwap = ExerciseCatalog.instance.resolveToExercise(
        name: 'Box Squat (Pain-Free ROM)',
        sets: 3,
        reps: 10,
      );
      expect(rehabSwap.catalogId, isNull);
      expect(rehabSwap.isCustom, isTrue);
      expect(rehabSwap.name, 'Box Squat (Pain-Free ROM)');
    });

    test('formatPromptBlock includes all 8 canonical muscle groups and catalog rules', () {
      final block = ExerciseCatalog.instance.formatPromptBlock();
      for (final group in kCanonicalMuscleGroups) {
        expect(block, contains('$group: '));
      }
      expect(block, contains('chest_barbell_bench_press'));
      expect(block, contains('isCustom'));
    });
  });
}

class _FakeLegacyBinaryReader implements BinaryReader {
  _FakeLegacyBinaryReader(this._tokens);

  final List<dynamic> _tokens;
  int _pos = 0;

  @override
  int readByte() => _tokens[_pos++] as int;

  @override
  dynamic read([int? typeId]) => _tokens[_pos++];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
