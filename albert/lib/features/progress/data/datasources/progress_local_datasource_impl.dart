import '../../domain/entities/progress_stats.dart';
import 'progress_local_datasource.dart';

class ProgressLocalDataSourceImpl implements ProgressLocalDataSource {
  ProgressStats? _cachedStats;

  @override
  Future<ProgressStats?> getCachedStats() async => _cachedStats;

  @override
  Future<void> cacheStats(ProgressStats stats) async {
    _cachedStats = stats;
  }
}
