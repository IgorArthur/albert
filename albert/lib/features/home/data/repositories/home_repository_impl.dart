import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/home_summary.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_local_datasource.dart';

class HomeRepositoryImpl implements HomeRepository {
  final HomeLocalDataSource localDataSource;

  HomeRepositoryImpl({required this.localDataSource});

  @override
  Future<Either<Failure, HomeSummary>> getSummary() async {
    try {
      final summary = await localDataSource.getCachedSummary();
      if (summary != null) {
        return Right(summary);
      }
      return const Right(HomeSummary(
        level: 1,
        currentXp: 0,
        xpToNextLevel: 250,
        streakDays: 0,
        sessionsLogged: 0,
        nextWorkoutName: 'No routine',
      ));
    } catch (_) {
      return Left(CacheFailure());
    }
  }
}
