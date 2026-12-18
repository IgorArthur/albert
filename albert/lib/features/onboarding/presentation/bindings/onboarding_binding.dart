import 'package:get/get.dart';
import '../../data/datasources/onboarding_local_datasource.dart';
import '../../data/datasources/onboarding_remote_datasource.dart';
import '../../data/repositories/onboarding_repository_impl.dart';
import '../../domain/repositories/onboarding_repository.dart';
import '../../domain/usecases/get_onboarding_profile.dart';
import '../../domain/usecases/save_onboarding_profile.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OnboardingLocalDataSource>(
        () => OnboardingLocalDataSourceImpl());
    Get.lazyPut<OnboardingRemoteDataSource>(
        () => OnboardingRemoteDataSourceImpl());
    Get.lazyPut<OnboardingRepository>(() => OnboardingRepositoryImpl(
          localDataSource: Get.find<OnboardingLocalDataSource>(),
          remoteDataSource: Get.find<OnboardingRemoteDataSource>(),
        ));
    Get.lazyPut(() => SaveOnboardingProfile(Get.find<OnboardingRepository>()));
    Get.lazyPut(() => GetOnboardingProfile(Get.find<OnboardingRepository>()));
    Get.lazyPut(() => OnboardingController(
          saveOnboardingProfile: Get.find<SaveOnboardingProfile>(),
        ));
  }
}
