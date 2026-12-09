import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/onboarding_profile.dart';

abstract class OnboardingRepository {
  Future<Either<Failure, OnboardingProfile?>> getProfile();
  Future<Either<Failure, void>> saveProfile(OnboardingProfile profile);
  Future<bool> isCompleted();
}
