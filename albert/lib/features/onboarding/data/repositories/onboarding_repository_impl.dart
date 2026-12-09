import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/onboarding_profile.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../datasources/onboarding_local_datasource.dart';
import '../datasources/onboarding_remote_datasource.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  OnboardingRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  final OnboardingLocalDataSource localDataSource;
  final OnboardingRemoteDataSource remoteDataSource;

  @override
  Future<Either<Failure, OnboardingProfile?>> getProfile() async {
    try {
      final local = await localDataSource.getCachedProfile();
      if (local != null) return Right(local);
      final remote = await remoteDataSource.fetchProfile();
      if (remote != null) {
        await localDataSource.cacheProfile(remote);
      }
      return Right(remote);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> saveProfile(OnboardingProfile profile) async {
    try {
      await localDataSource.cacheProfile(profile);
      await remoteDataSource.saveProfile(profile);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<bool> isCompleted() async {
    try {
      final remote = await remoteDataSource.fetchUserOnboarding();
      if (remote.onboarded) {
        if (remote.state != null) {
          await localDataSource.cacheProfile(remote.state!);
        }
        return true;
      }
      return false;
    } catch (_) {
      return localDataSource.isCompleted();
    }
  }
}
