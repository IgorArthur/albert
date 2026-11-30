import '../../domain/entities/home_summary.dart';

abstract class HomeLocalDataSource {
  /// Builds a [HomeSummary] from locally‑available data (Hive boxes, cached
  /// controllers).  Returns `null` when no data is available yet.
  Future<HomeSummary?> getCachedSummary();
}
