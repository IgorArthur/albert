// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exercise.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ExerciseAdapter extends TypeAdapter<Exercise> {
  @override
  final int typeId = 1;

  @override
  Exercise read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Exercise(
      name: fields[0] as String,
      sets: fields[1] as int,
      reps: fields[2] as int,
      kg: fields[3] as double,
      bisetWith: fields[4] as int?,
      catalogId: fields[5] as String?,
      muscleGroup: fields[6] as String?,
      imageUrl: fields[7] as String?,
      videoUrl: fields[8] as String?,
      isCustom: fields[9] == null ? false : fields[9] as bool,
      equipment: fields[10] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, Exercise obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.sets)
      ..writeByte(2)
      ..write(obj.reps)
      ..writeByte(3)
      ..write(obj.kg)
      ..writeByte(4)
      ..write(obj.bisetWith)
      ..writeByte(5)
      ..write(obj.catalogId)
      ..writeByte(6)
      ..write(obj.muscleGroup)
      ..writeByte(7)
      ..write(obj.imageUrl)
      ..writeByte(8)
      ..write(obj.videoUrl)
      ..writeByte(9)
      ..write(obj.isCustom)
      ..writeByte(10)
      ..write(obj.equipment);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExerciseAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
