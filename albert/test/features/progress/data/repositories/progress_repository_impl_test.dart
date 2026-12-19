import 'package:albert/core/error/exceptions.dart';
import 'package:albert/core/error/failures.dart';
import 'package:albert/core/usecases/usecase.dart';
import 'package:albert/features/progress/data/datasources/progress_local_datasource.dart';
import 'package:albert/features/progress/data/datasources/progress_remote_datasource.dart';
import 'package:albert/features/progress/data/repositories/progress_repository_impl.dart';
import 'package:albert/features/progress/domain/entities/daily_progress.dart';
import 'package:albert/features/progress/domain/entities/progress_stats.dart';
import 'package:albert/features/progress/domain/usecases/get_daily_progress.dart';
import 'package:albert/features/progress/domain/usecases/get_progress_stats.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockProgressRemoteDataSource extends Mock
    implements ProgressRemoteDataSource {}

class MockProgressLocalDataSource extends Mock
    implements ProgressLocalDataSource {}

void main() {
  late ProgressRepositoryImpl repository;
  late MockProgressRemoteDataSource mockRemote;
  late MockProgressLocalDataSource mockLocal;
  late GetProgressStats getProgressStats;
  late GetDailyProgress getDailyProgress;

  setUp(() {
    mockRemote = MockProgressRemoteDataSource();
    mockLocal = MockProgressLocalDataSource();
    repository = ProgressRepositoryImpl(
      remoteDataSource: mockRemote,
      localDataSource: mockLocal,
    );
    getProgressStats = GetProgressStats(repository);
    getDailyProgress = GetDailyProgress(repository);
  });

  const tStats = ProgressStats(
    level: 2,
    currentXp: 50,
    xpToNextLevel: 250,
    streakDays: 3,
    totalSessions: 5,
    totalSets: 20,
    totalVolume: 1500,
    totalTimeSeconds: 1800,
  );

  group('GetProgressStats', () {
    test('should return cached stats when available', () async {
      when(() => mockLocal.getCachedStats()).thenAnswer((_) async => tStats);

      final result = await getProgressStats(NoParams());

      verify(() => mockLocal.getCachedStats()).called(1);
      expect(result, equals(const Right(tStats)));
    });

    test('should return default ProgressStats when cache is null', () async {
      when(() => mockLocal.getCachedStats()).thenAnswer((_) async => null);

      final result = await getProgressStats(NoParams());

      expect(
        result,
        equals(const Right(ProgressStats(
          level: 1,
          currentXp: 0,
          xpToNextLevel: 250,
          streakDays: 0,
          totalSessions: 0,
          totalSets: 0,
          totalVolume: 0,
          totalTimeSeconds: 0,
        ))),
      );
    });

    test('should return CacheFailure when local datasource throws CacheException',
        () async {
      when(() => mockLocal.getCachedStats()).thenThrow(CacheException());

      final result = await getProgressStats(NoParams());

      expect(result, equals(Left(CacheFailure())));
    });
  });

  group('GetDailyProgress', () {
    test('should return empty list by default', () async {
      final result = await getDailyProgress(const GetDailyProgressParams(days: 14));
      expect(result, equals(const Right<Failure, List<DailyProgressEntity>>([])));
    });
  });
}
