import '../../domain/entities/progress_stats.dart';

/// Abstracts Firestore calls for progress data so the repository
/// stays framework‑agnostic and testable.
abstract class ProgressRemoteDataSource {
  Future<ProgressStats?> fetchStats(String uid);
  Future<void> uploadStats(String uid, ProgressStats stats);
}
