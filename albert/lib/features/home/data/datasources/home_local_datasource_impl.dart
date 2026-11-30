import '../../domain/entities/home_summary.dart';
import 'home_local_datasource.dart';

class HomeLocalDataSourceImpl implements HomeLocalDataSource {
  HomeSummary? _cachedSummary;

  @override
  Future<HomeSummary?> getCachedSummary() async => _cachedSummary;

  Future<void> cacheSummary(HomeSummary summary) async {
    _cachedSummary = summary;
  }
}
