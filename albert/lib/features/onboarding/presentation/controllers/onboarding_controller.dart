import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import '../../../utils/go_router/files/routes.dart';
import '../../data/datasources/onboarding_local_datasource.dart';
import '../../data/datasources/onboarding_remote_datasource.dart';
import '../../domain/entities/onboarding_profile.dart';
import '../../domain/usecases/save_onboarding_profile.dart';

class OnboardingController extends GetxController {
  OnboardingController({required this.saveOnboardingProfile});

  final SaveOnboardingProfile saveOnboardingProfile;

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
    try {
      final local = OnboardingLocalDataSourceImpl();
      var step = await local.getSavedStep();
      var saved = await local.getCachedProfile();

      if (saved == null) {
        final remote = await OnboardingRemoteDataSourceImpl().fetchUserOnboarding();
        if (remote.state != null) {
          saved = remote.state;
          step = remote.step;
        }
      }

      if (saved != null) {
        selectedGoal.value = saved.goal;
        selectedSport.value = saved.sport;
        selectedLevel.value = saved.experienceLevel;
        daysPerWeek.value = saved.daysPerWeek;
        sessionMinutes.value = saved.sessionMinutes;
        selectedPlace.value = saved.place;
        selectedLimitations.assignAll(
          saved.limitations.isEmpty ? ['None'] : saved.limitations,
        );
        limitationNoteController.text = saved.limitationNote;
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

  OnboardingProfile _buildDraft({bool completed = false}) => OnboardingProfile(
        goal: selectedGoal.value,
        sport: selectedGoal.value == 'Sport preparation'
            ? selectedSport.value
            : null,
        experienceLevel: selectedLevel.value,
        daysPerWeek: daysPerWeek.value,
        sessionMinutes: sessionMinutes.value,
        place: selectedPlace.value,
        limitations:
            selectedLimitations.where((e) => e != 'None').toList(),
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

  void nextPage(BuildContext context) {
    if (currentPage.value < 4) {
      final nextStep = currentPage.value + 1;
      _persistStep(nextStep);
      pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else {
      complete(context);
    }
  }

  void previousPage() {
    if (currentPage.value > 0) {
      pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> complete(BuildContext context, {bool skipped = false}) async {
    isSaving.value = true;
    final profile = OnboardingProfile(
      goal: selectedGoal.value,
      sport: selectedGoal.value == 'Sport preparation'
          ? selectedSport.value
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
    );
    await saveOnboardingProfile(profile);
    if (!skipped) {
      await Future.delayed(const Duration(milliseconds: 1500));
    }
    isSaving.value = false;
    if (context.mounted) {
      context.go(Routes.homePage);
    }
  }

  @override
  void onClose() {
    pageController.dispose();
    limitationNoteController.dispose();
    super.onClose();
  }
}
