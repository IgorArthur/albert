import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../../utils/go_router/files/routes.dart';
import '../../../workouts/presentation/getx/workouts_controller.dart';
import '../../data/datasources/onboarding_local_datasource.dart';
import '../../data/datasources/onboarding_plan_generator.dart';
import '../../data/datasources/onboarding_remote_datasource.dart';
import '../../domain/entities/onboarding_profile.dart';
import '../../domain/usecases/save_onboarding_profile.dart';

class OnboardingController extends GetxController {
  OnboardingController({required this.saveOnboardingProfile});

  final SaveOnboardingProfile saveOnboardingProfile;

  static const Cubic _stepCurve = Cubic(0.32, 0.72, 0.0, 1.0);

  static const goals = [
    'Lose weight',
    'Gain muscle mass',
    'Strength',
    'Sport preparation',
    'General fitness',
  ];

  static const sports = [
    'Running',
    'Cycling',
    'Swimming',
    'Football/Soccer',
    'Basketball',
    'Tennis/Padel',
    'Martial Arts/Boxing',
    'CrossFit',
    'Climbing',
    'Other',
  ];

  static const levels = ['Beginner', 'Intermediate', 'Advanced'];
  static const places = ['Full Gym', 'Home (Dumbbells/Bands)', 'Bodyweight'];
  static const limitationOptions = [
    'None',
    'Knee',
    'Lower back',
    'Shoulder',
    'Wrist/Elbow',
    'Mobility/Wheelchair',
  ];

  final pageController = PageController();
  final currentPage = 0.obs;
  final isSaving = false.obs;
  final guestPlanReady = false.obs;
  final disclaimerAccepted = false.obs;

  final selectedGoal = 'Gain muscle mass'.obs;
  final selectedSport = RxnString();
  final selectedLevel = 'Beginner'.obs;
  final daysPerWeek = 3.obs;
  final sessionMinutes = 45.obs;
  final selectedPlace = 'Full Gym'.obs;
  final selectedLimitations = <String>['None'].obs;
  final limitationNoteController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _restoreState();
  }

  Future<void> _restoreState() async {
    guestPlanReady.value = false;
    try {
      final local = OnboardingLocalDataSourceImpl();
      var step = await local.getSavedStep();
      var saved = await local.getCachedProfile();

      if (saved == null) {
        final remote =
            await OnboardingRemoteDataSourceImpl().fetchUserOnboarding();
        if (remote.state != null) {
          saved = remote.state;
          step = remote.step;
        }
      }

      if (saved != null) {
        selectedGoal.value = saved.goal;
        selectedSport.value = saved.sport;
        if (selectedGoal.value == 'Sport preparation' &&
            (selectedSport.value == null || selectedSport.value!.isEmpty)) {
          selectedSport.value = sports.first;
        }
        selectedLevel.value = saved.experienceLevel;
        daysPerWeek.value = saved.daysPerWeek;
        sessionMinutes.value = saved.sessionMinutes;
        selectedPlace.value = saved.place;
        selectedLimitations.assignAll(
          saved.limitations.isEmpty ? ['None'] : saved.limitations,
        );
        limitationNoteController.text = saved.limitationNote;
        disclaimerAccepted.value = saved.disclaimerAcceptedAt != null;
      }

      final clampedStep = step.clamp(0, 4);
      if (clampedStep > 0) {
        currentPage.value = clampedStep;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (pageController.hasClients) {
            pageController.jumpToPage(clampedStep);
          }
        });
      }
    } catch (_) {}
  }

  void selectGoal(String goal) {
    selectedGoal.value = goal;
    if (goal == 'Sport preparation' &&
        (selectedSport.value == null || selectedSport.value!.isEmpty)) {
      selectedSport.value = sports.first;
    }
  }

  bool get isGoalStepValid =>
      selectedGoal.value != 'Sport preparation' ||
      (selectedSport.value != null && selectedSport.value!.isNotEmpty);

  OnboardingProfile _buildDraft({bool completed = false}) => OnboardingProfile(
        goal: selectedGoal.value,
        sport: selectedGoal.value == 'Sport preparation'
            ? (selectedSport.value ?? sports.first)
            : null,
        experienceLevel: selectedLevel.value,
        daysPerWeek: daysPerWeek.value,
        sessionMinutes: sessionMinutes.value,
        place: selectedPlace.value,
        limitations: selectedLimitations.where((e) => e != 'None').toList(),
        limitationNote: limitationNoteController.text.trim(),
        completed: completed,
      );

  Future<void> _persistStep(int step) async {
    final draft = _buildDraft(completed: false);
    try {
      await OnboardingLocalDataSourceImpl().saveStepState(step, draft);
      await OnboardingRemoteDataSourceImpl().saveStepState(step, draft);
    } catch (_) {}
  }

  void toggleLimitation(String item) {
    if (item == 'None') {
      selectedLimitations.assignAll(['None']);
      return;
    }
    selectedLimitations.remove('None');
    if (selectedLimitations.contains(item)) {
      selectedLimitations.remove(item);
      if (selectedLimitations.isEmpty) selectedLimitations.add('None');
    } else {
      selectedLimitations.add(item);
    }
  }

  bool get isSignedIn => FirebaseAuth.instance.currentUser != null;

  int get totalSteps => isSignedIn ? 5 : 4;

  List<String> get availableGoals =>
      isSignedIn ? goals : goals.where((g) => g != 'Sport preparation').toList();

  void nextPage(BuildContext context) {
    if (currentPage.value < totalSteps - 1) {
      final nextStep = currentPage.value + 1;
      _persistStep(nextStep);
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        pageController.jumpToPage(nextStep);
      } else {
        pageController.nextPage(
          duration: const Duration(milliseconds: 320),
          curve: _stepCurve,
        );
      }
    } else {
      complete(context);
    }
  }

  void previousPage([BuildContext? context]) {
    if (currentPage.value > 0) {
      final prevStep = currentPage.value - 1;
      final disableAnimations =
          context != null && MediaQuery.disableAnimationsOf(context);
      if (disableAnimations) {
        pageController.jumpToPage(prevStep);
      } else {
        pageController.previousPage(
          duration: const Duration(milliseconds: 320),
          curve: _stepCurve,
        );
      }
    }
  }

  Future<void> complete(BuildContext context, {bool skipped = false}) async {
    isSaving.value = true;
    final profile = OnboardingProfile(
      goal: selectedGoal.value,
      sport: selectedGoal.value == 'Sport preparation'
          ? (selectedSport.value ?? sports.first)
          : null,
      experienceLevel: selectedLevel.value,
      daysPerWeek: daysPerWeek.value,
      sessionMinutes: sessionMinutes.value,
      place: selectedPlace.value,
      limitations: skipped
          ? const []
          : selectedLimitations.where((e) => e != 'None').toList(),
      limitationNote: skipped ? '' : limitationNoteController.text.trim(),
      completed: true,
      disclaimerAcceptedAt: DateTime.now(),
    );
    await saveOnboardingProfile(profile);
    if (!skipped) {
      await OnboardingPlanGenerator().generateAndSave(profile);
      if (Get.isRegistered<WorkoutsController>()) {
        WorkoutsController.to.refreshRoutines();
      }
    }
    isSaving.value = false;
    if (!skipped && !isSignedIn) {
      guestPlanReady.value = true;
      return;
    }
    guestPlanReady.value = false;
    if (context.mounted) {
      context.go(Routes.homePage);
    }
  }

  void finishGuestOnboarding(BuildContext context) {
    guestPlanReady.value = false;
    context.go(Routes.homePage);
  }

  void goToLogin(BuildContext context) {
    guestPlanReady.value = false;
    context.go(Routes.loginPage);
  }

  @override
  void onClose() {
    pageController.dispose();
    limitationNoteController.dispose();
    super.onClose();
  }
}
