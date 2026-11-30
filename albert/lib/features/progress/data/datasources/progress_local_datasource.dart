import '../../domain/entities/progress_stats.dart';

/// Abstracts local (Hive) session reading for progress calculations.
abstract class ProgressLocalDataSource {
  Future<ProgressStats?> getCachedStats();
  Future<void> cacheStats(ProgressStats stats);
}
