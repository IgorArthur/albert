import 'package:albert/features/utils/utils.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/profile/domain/models/user_profile.dart';
import 'package:albert/features/profile/domain/repositories/profile_repository.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/controllers/workout_controller.dart';
import 'package:albert/features/workouts/domain/usecases/get_workouts.dart';
import 'package:albert/features/login/domain/usecases/sign_in_with_google.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_local_datasource.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_remote_datasource.dart';
import 'package:albert/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:albert/core/usecases/usecase.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LoginController extends GetxController {
  static LoginController get to => Get.find();

  // ─── Actions ──────────────────────────────────────────────────────────────

  void continueWithGoogle(BuildContext context) async {
    debugPrint('Google Sign-In pressed');
    showLoadingOverlay(context, 'login_loading'.tr);
    bool success = false;

    try {
      final signInUseCase = Get.find<SignInWithGoogle>();
      final result = await signInUseCase(NoParams());

      await result.fold(
        (failure) async {
          throw Exception(failure.message);
        },
        (user) async {
          final profileRepo = Get.find<ProfileRepository>();
          final existing = await profileRepo.getProfile();

          final profile = UserProfile(
            uid: user.uid,
            email: user.email.isNotEmpty ? user.email : (existing?.email ?? ''),
            displayName: user.displayName.isNotEmpty
                ? user.displayName
                : (existing?.displayName ?? 'Athlete'),
            photoUrl:
                user.photoUrl.isNotEmpty ? user.photoUrl : (existing?.photoUrl ?? ''),
            avatar: existing?.avatar ?? '💪',
            heightCm: existing?.heightCm ?? 180.0,
            weightKg: existing?.weightKg ?? 75.0,
            dateOfBirth: existing?.dateOfBirth ?? DateTime(1998, 10, 24),
          );
          await profileRepo.saveProfile(profile);

          if (Get.isRegistered<ProfileController>()) {
            ProfileController.to.loadUserFromStorage();
          }

          // Hydrate stored Routines from Firestore
          if (Get.isRegistered<WorkoutsController>()) {
            WorkoutsController.to.refreshRoutines();
          }

          // Hydrate stored Workouts from Firestore
          if (Get.isRegistered<GetWorkouts>()) {
            try {
              final workoutsResult =
                  await Get.find<GetWorkouts>().call(NoParams());
              workoutsResult.fold(
                (failure) => debugPrint(
                    'Error hydrating workouts from Firestore: ${failure.message}'),
                (list) => debugPrint(
                    'Successfully hydrated ${list.length} workouts from Firestore'),
              );
            } catch (e) {
              debugPrint('Error during workout hydration: $e');
            }
          }

          if (Get.isRegistered<WorkoutController>()) {
            Get.find<WorkoutController>().loadWorkouts();
          }

          // Hydrate stored Progress stats from Firestore
          if (Get.isRegistered<ProgressController>()) {
            await ProgressController.to.fetchProgressFromRemote();
          }

          debugPrint('User logged in with Google: ${user.displayName}');
          success = true;
        },
      );
    } catch (e) {
      debugPrint('Error during Google Sign-In: $e');
      Get.snackbar(
        'Error',
        'Failed to sign in with Google. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.withValues(alpha: 0.8),
        colorText: Colors.white,
      );
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    if (success) {
      final done = await OnboardingRepositoryImpl(
        localDataSource: OnboardingLocalDataSourceImpl(),
        remoteDataSource: OnboardingRemoteDataSourceImpl(),
      ).isCompleted();
      router.go(done ? Routes.homePage : Routes.onboardingPage);
    }
  }

  Future<void> continueWithoutLogin() async {
    debugPrint('Continue without login pressed');
    final done = await OnboardingLocalDataSourceImpl().isCompleted();
    router.go(done ? Routes.homePage : Routes.onboardingPage);
  }
}
