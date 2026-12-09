import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/onboarding_profile.dart';
import '../repositories/onboarding_repository.dart';

class GetOnboardingProfile implements UseCase<OnboardingProfile?, NoParams> {
  GetOnboardingProfile(this.repository);
  final OnboardingRepository repository;

  @override
  Future<Either<Failure, OnboardingProfile?>> call(NoParams params) =>
      repository.getProfile();
}
