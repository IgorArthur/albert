import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/progress_stats.dart';
import 'progress_remote_datasource.dart';

class ProgressRemoteDataSourceImpl implements ProgressRemoteDataSource {
  final FirebaseFirestore? _firestore;
  ProgressRemoteDataSourceImpl([this._firestore]);

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _progressDoc(String uid) =>
      firestore.collection('users').doc(uid).collection('progress').doc('stats');

  @override
  Future<ProgressStats?> fetchStats(String uid) async {
    try {
      final snapshot = await _progressDoc(uid).get();
      if (snapshot.exists && snapshot.data() != null) {
        final d = snapshot.data()!;
        return ProgressStats(
          level: d['level'] as int? ?? 1,
          currentXp: d['currentXp'] as int? ?? 0,
          xpToNextLevel: d['xpToNextLevel'] as int? ?? 250,
          streakDays: d['streakDays'] as int? ?? 0,
          totalSessions: d['totalSessions'] as int? ?? 0,
          totalSets: d['totalSets'] as int? ?? 0,
          totalVolume: d['totalVolume'] as int? ?? 0,
          totalTimeSeconds: d['totalTimeSeconds'] as int? ?? 0,
        );
      }
      return null;
    } catch (_) {
      throw ServerException();
    }
  }

  @override
  Future<void> uploadStats(String uid, ProgressStats stats) async {
    try {
      await _progressDoc(uid).set({
        'level': stats.level,
        'currentXp': stats.currentXp,
        'xpToNextLevel': stats.xpToNextLevel,
        'streakDays': stats.streakDays,
        'totalSessions': stats.totalSessions,
        'totalSets': stats.totalSets,
        'totalVolume': stats.totalVolume,
        'totalTimeSeconds': stats.totalTimeSeconds,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      throw ServerException();
    }
  }
}
