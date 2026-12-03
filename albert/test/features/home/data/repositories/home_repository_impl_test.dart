import 'package:albert/core/error/failures.dart';
import 'package:albert/core/usecases/usecase.dart';
import 'package:albert/features/home/data/datasources/home_local_datasource.dart';
import 'package:albert/features/home/data/repositories/home_repository_impl.dart';
import 'package:albert/features/home/domain/entities/home_summary.dart';
import 'package:albert/features/home/domain/usecases/get_home_summary.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockHomeLocalDataSource extends Mock implements HomeLocalDataSource {}

void main() {
  late HomeRepositoryImpl repository;
  late MockHomeLocalDataSource mockLocal;
  late GetHomeSummary getHomeSummary;

  setUp(() {
    mockLocal = MockHomeLocalDataSource();
    repository = HomeRepositoryImpl(localDataSource: mockLocal);
    getHomeSummary = GetHomeSummary(repository);
  });

  const tSummary = HomeSummary(
    level: 3,
    currentXp: 120,
    xpToNextLevel: 250,
    streakDays: 5,
    sessionsLogged: 12,
    nextWorkoutName: 'Push Day',
  );

  group('HomeRepositoryImpl & GetHomeSummary', () {
    test('should return cached summary when available', () async {
      when(() => mockLocal.getCachedSummary()).thenAnswer((_) async => tSummary);

      final result = await getHomeSummary(NoParams());

      verify(() => mockLocal.getCachedSummary()).called(1);
      expect(result, equals(const Right(tSummary)));
    });

    test('should return default HomeSummary when cache is null', () async {
      when(() => mockLocal.getCachedSummary()).thenAnswer((_) async => null);

      final result = await getHomeSummary(NoParams());

      expect(
        result,
        equals(const Right(HomeSummary(
          level: 1,
          currentXp: 0,
          xpToNextLevel: 250,
          streakDays: 0,
          sessionsLogged: 0,
          nextWorkoutName: 'No routine',
        ))),
      );
    });

    test('should return CacheFailure when datasource throws', () async {
      when(() => mockLocal.getCachedSummary()).thenThrow(Exception('cache error'));

      final result = await getHomeSummary(NoParams());

      expect(result, equals(Left(CacheFailure())));
    });
  });
}
