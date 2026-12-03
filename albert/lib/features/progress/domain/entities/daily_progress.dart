import 'package:equatable/equatable.dart';

/// Domain entity representing a single day of workout progress.
class DailyProgressEntity extends Equatable {
  final DateTime date;
  final String dayLabel;
  final String dateNum;
  final int sets;
  final int volume;

  const DailyProgressEntity({
    required this.date,
    required this.dayLabel,
    required this.dateNum,
    required this.sets,
    required this.volume,
  });

  @override
  List<Object?> get props => [date, dayLabel, dateNum, sets, volume];
}
