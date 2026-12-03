import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/daily_progress.dart';
import '../entities/progress_stats.dart';

abstract class ProgressRepository {
  /// Return aggregate stats computed from local + remote sessions.
  Future<Either<Failure, ProgressStats>> getStats();

  /// Return daily progress data for the last [days] days.
  Future<Either<Failure, List<DailyProgressEntity>>> getDailyProgress(int days);

  /// Sync computed stats to the remote backend.
  Future<Either<Failure, void>> syncStats(ProgressStats stats);
}
