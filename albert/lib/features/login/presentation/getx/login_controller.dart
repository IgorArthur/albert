import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/utils.dart';
import 'package:albert/features/login/data/services/account_sync_service.dart';
import 'package:albert/features/login/domain/entities/auth_user.dart';
import 'package:albert/features/login/domain/usecases/sign_in_with_google.dart';
import 'package:albert/features/login/presentation/widgets/sync_conflict_dialog.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_local_datasource.dart';
import 'package:albert/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:albert/features/profile/domain/models/user_profile.dart';
import 'package:albert/features/profile/domain/repositories/profile_repository.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/core/usecases/usecase.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LoginController extends GetxController {
  static LoginController get to => Get.find();

  AccountSyncService _syncService() => AccountSyncService();

  // ─── Actions ──────────────────────────────────────────────────────────────

  void continueWithGoogle(BuildContext context) async {
    debugPrint('Google Sign-In pressed');
    showLoadingOverlay(context, 'login_loading'.tr);
    var overlayOpen = true;

    void closeOverlay() {
      if (overlayOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      overlayOpen = false;
    }

    final sync = _syncService();
    bool? onboarded;

    try {
      // 1. Snapshot local (guest) data BEFORE signing in.
      final local = await sync.inspectLocalState();

      // 2. Sign in with Google.
      final result = await Get.find<SignInWithGoogle>()(NoParams());
      final AuthUser user = result.fold(
        (failure) => throw Exception(failure.message),
        (u) => u,
      );

      // 3. Inspect cloud data. If unreachable, keep local data untouched.
      CloudAccountSnapshot? cloud;
      try {
        cloud = await sync.fetchCloudSnapshot(user.uid);
      } catch (e) {
        debugPrint('Could not fetch cloud snapshot: $e');
      }

      if (cloud == null) {
        onboarded = await _offlineFallback(user, local);
      } else {
        final decision = AccountSyncService.resolveSyncDecision(
          hasLocalData: local.hasGuestDataForUser(user.uid),
          hasCloudData: cloud.hasMeaningfulData,
          hasCloudOnboarding: cloud.hasOnboardingData,
        );
        debugPrint('Login sync decision: $decision');

        switch (decision) {
          case SyncDecision.promptConflict:
            closeOverlay();
            if (!context.mounted) return;
            final choice = await showSyncConflictDialog(
              context,
              localRoutines: local.validWorkoutCount,
              cloudRoutines: cloud.validWorkoutCount,
            );
            if (!context.mounted) return;
            showLoadingOverlay(context, 'login_sync_applying'.tr);
            overlayOpen = true;
            onboarded = choice == SyncConflictChoice.overrideLocalWithCloud
                ? await sync.applyCloudOverridesLocal(user: user, cloud: cloud)
                : await sync.applyLocalOverridesCloud(
                    user: user, local: local, cloud: cloud);
            break;
          case SyncDecision.pullCloudToLocal:
            onboarded =
                await sync.applyCloudOverridesLocal(user: user, cloud: cloud);
            break;
          case SyncDecision.pushLocalToCloud:
            onboarded = await sync.applyLocalOverridesCloud(
                user: user, local: local, cloud: cloud);
            break;
          case SyncDecision.freshAccount:
            onboarded =
                await sync.initializeFreshAccount(user: user, local: local);
            break;
        }
      }
      debugPrint('User logged in with Google: ${user.displayName}');
    } catch (e) {
      debugPrint('Error during Google Sign-In: $e');
      onboarded = null;
      closeOverlay();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'login_google_error'.tr,
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.error100,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      closeOverlay();
    }

    if (onboarded != null) {
      router.go(onboarded ? Routes.homePage : Routes.onboardingPage);
    }
  }

  /// Cloud unreachable: save the profile, keep local data and route by local
  /// onboarding state. Normal per-feature sync resumes once online.
  Future<bool> _offlineFallback(AuthUser user, LocalAccountSnapshot local) async {
    final existing = local.existingProfile;
    await Get.find<ProfileRepository>().saveProfile(UserProfile(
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
    ));
    if (Get.isRegistered<ProfileController>()) {
      ProfileController.to.loadUserFromStorage();
    }
    if (Get.isRegistered<OnboardingController>()) {
      Get.delete<OnboardingController>(force: true);
    }
    return (local.onboardingProfile?.completed ?? false) ||
        local.routines.isNotEmpty;
  }

  Future<void> continueWithoutLogin() async {
    debugPrint('Continue without login pressed');
    final done = await OnboardingLocalDataSourceImpl().isCompleted();
    router.go(done ? Routes.homePage : Routes.onboardingPage);
  }
}
