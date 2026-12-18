import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/daily_progress.dart';
import '../../domain/entities/progress_stats.dart';
import '../../domain/repositories/progress_repository.dart';
import '../datasources/progress_local_datasource.dart';
import '../datasources/progress_remote_datasource.dart';

class ProgressRepositoryImpl implements ProgressRepository {
  final ProgressRemoteDataSource remoteDataSource;
  final ProgressLocalDataSource localDataSource;

  ProgressRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  String? get _uid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, ProgressStats>> getStats() async {
    final uid = _uid;
    if (uid != null) {
      try {
        final remote = await remoteDataSource.fetchStats(uid);
        if (remote != null) {
          await localDataSource.cacheStats(remote);
          return Right(remote);
        }
      } on ServerException {
        // Fall through to local cache
      }
    }

    try {
      final cached = await localDataSource.getCachedStats();
      if (cached != null) return Right(cached);
      // Return defaults when no data is available yet
      return const Right(ProgressStats(
        level: 1,
        currentXp: 0,
        xpToNextLevel: 250,
        streakDays: 0,
        totalSessions: 0,
        totalSets: 0,
        totalVolume: 0,
        totalTimeSeconds: 0,
      ));
    } on CacheException {
      return Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, List<DailyProgressEntity>>> getDailyProgress(int days) async {
    // Placeholder – the existing ProgressController computes this inline.
    // A future refactor can move that logic here.
    return const Right([]);
  }

  @override
  Future<Either<Failure, void>> syncStats(ProgressStats stats) async {
    final uid = _uid;
    if (uid == null) return const Right(null);
    try {
      await remoteDataSource.uploadStats(uid, stats);
      return const Right(null);
    } on ServerException {
      return Left(ServerFailure());
    }
  }
}
