import 'package:equatable/equatable.dart';

/// Domain entity aggregating the user's overall progress stats.
class ProgressStats extends Equatable {
  final int level;
  final int currentXp;
  final int xpToNextLevel;
  final int streakDays;
  final int totalSessions;
  final int totalSets;
  final int totalVolume;
  final int totalTimeSeconds;

  const ProgressStats({
    required this.level,
    required this.currentXp,
    required this.xpToNextLevel,
    required this.streakDays,
    required this.totalSessions,
    required this.totalSets,
    required this.totalVolume,
    required this.totalTimeSeconds,
  });

  @override
  List<Object?> get props => [
        level,
        currentXp,
        xpToNextLevel,
        streakDays,
        totalSessions,
        totalSets,
        totalVolume,
        totalTimeSeconds,
      ];
}
