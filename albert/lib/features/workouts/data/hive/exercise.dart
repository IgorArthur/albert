import 'package:hive/hive.dart';

part 'exercise.g.dart';

@HiveType(typeId: 1)
class Exercise extends HiveObject {
  Exercise({
    required this.name,
    required this.sets,
    required this.reps,
    required this.kg,
    this.bisetWith,
    this.catalogId,
    this.muscleGroup,
    this.imageUrl,
    this.videoUrl,
    this.isCustom = false,
    this.equipment,
  });

  @HiveField(0) String name;
  @HiveField(1) int sets;
  @HiveField(2) int reps;
  @HiveField(3) double kg;

  /// Index (within the same routine/session) of the primary exercise this one
  /// is paired with as a biset. Null when not part of a biset.
  @HiveField(4) int? bisetWith;

  /// Optional reference to `assets/data/exercise_catalog.json` entry id.
  @HiveField(5) String? catalogId;

  /// Canonical muscle group key (`chest`, `back`, `legs`, `shoulders`, `arms`, `core`, `glutes`, `cardio`).
  @HiveField(6) String? muscleGroup;

  /// Optional exercise demonstration image URL (reserved for future media).
  @HiveField(7) String? imageUrl;

  /// Optional exercise demonstration video URL (reserved for future media).
  @HiveField(8) String? videoUrl;

  /// True when the user explicitly created a custom exercise outside the catalog.
  @HiveField(9, defaultValue: false) bool isCustom;

  /// Optional equipment key (`barbell`, `dumbbell`, `cable`, `machine`, `bodyweight`, `other`).
  @HiveField(10) String? equipment;

  Exercise copyWith({
    String? name,
    int? sets,
    int? reps,
    double? kg,
    int? bisetWith,
    bool clearBiset = false,
    String? catalogId,
    bool clearCatalogId = false,
    String? muscleGroup,
    String? imageUrl,
    String? videoUrl,
    bool? isCustom,
    String? equipment,
    bool clearEquipment = false,
  }) {
    return Exercise(
      name: name ?? this.name,
      sets: sets ?? this.sets,
      reps: reps ?? this.reps,
      kg: kg ?? this.kg,
      bisetWith: clearBiset ? null : (bisetWith ?? this.bisetWith),
      catalogId: clearCatalogId ? null : (catalogId ?? this.catalogId),
      muscleGroup: muscleGroup ?? this.muscleGroup,
      imageUrl: imageUrl ?? this.imageUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      isCustom: isCustom ?? this.isCustom,
      equipment: clearEquipment ? null : (equipment ?? this.equipment),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'sets': sets,
        'reps': reps,
        'kg': kg,
        if (bisetWith != null) 'bisetWith': bisetWith,
        if (catalogId != null) 'catalogId': catalogId,
        if (muscleGroup != null) 'muscleGroup': muscleGroup,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (videoUrl != null) 'videoUrl': videoUrl,
        if (isCustom) 'isCustom': isCustom,
        if (equipment != null) 'equipment': equipment,
      };

  factory Exercise.fromMap(Map<String, dynamic> map) => Exercise(
        name: map['name'] as String? ?? '',
        sets: (map['sets'] as num?)?.toInt() ?? 0,
        reps: (map['reps'] as num?)?.toInt() ?? 0,
        kg: (map['kg'] as num?)?.toDouble() ?? 0.0,
        bisetWith: (map['bisetWith'] as num?)?.toInt(),
        catalogId: map['catalogId'] as String?,
        muscleGroup: map['muscleGroup'] as String?,
        imageUrl: map['imageUrl'] as String?,
        videoUrl: map['videoUrl'] as String?,
        isCustom: map['isCustom'] as bool? ?? false,
        equipment: map['equipment'] as String?,
      );
}