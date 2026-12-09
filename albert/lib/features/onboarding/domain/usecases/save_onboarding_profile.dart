import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecases/usecase.dart';
import '../entities/onboarding_profile.dart';
import '../repositories/onboarding_repository.dart';

class SaveOnboardingProfile implements UseCase<void, OnboardingProfile> {
  SaveOnboardingProfile(this.repository);
  final OnboardingRepository repository;

  @override
  Future<Either<Failure, void>> call(OnboardingProfile params) =>
      repository.saveProfile(params);
}
