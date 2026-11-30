import 'package:equatable/equatable.dart';

class HomeSummary extends Equatable {
  final int level;
  final int currentXp;
  final int xpToNextLevel;
  final int streakDays;
  final int sessionsLogged;
  final String nextWorkoutName;

  const HomeSummary({
    required this.level,
    required this.currentXp,
    required this.xpToNextLevel,
    required this.streakDays,
    required this.sessionsLogged,
    required this.nextWorkoutName,
  });

  @override
  List<Object?> get props => [
        level,
        currentXp,
        xpToNextLevel,
        streakDays,
        sessionsLogged,
        nextWorkoutName,
      ];
}
