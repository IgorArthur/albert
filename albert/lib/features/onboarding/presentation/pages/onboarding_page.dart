import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/disclaimer/health_disclaimer_dialog.dart';
import '../controllers/onboarding_controller.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<OnboardingController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Obx(() {
          if (c.guestPlanReady.value && !c.isSignedIn) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      color: AppColors.primary100,
                      size: 56,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Your starter workout is ready!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'We built a starter workout plan based on your preferences.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.neutral60,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary100.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.primary100,
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Reminder: sign in anytime to ask Coach Albert custom questions and sync your progress.',
                              style: TextStyle(
                                color: AppColors.neutral60,
                                fontSize: 12.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => c.finishGuestOnboarding(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary100,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Continue to Home',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => c.goToLogin(context),
                      child: const Text(
                        'Sign in now',
                        style: TextStyle(color: AppColors.neutral60),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          if (c.isSaving.value) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: AppColors.primary100,
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Generating your custom workout...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Coach Albert is tailoring a plan for your goals, schedule, and needs.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.neutral60,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Obx(() => c.currentPage.value > 0
                      ? IconButton(
                          onPressed: c.previousPage,
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: isDark ? Colors.white : Colors.black,
                            size: 20,
                          ),
                        )
                      : const SizedBox(width: 48)),
                  Expanded(
                    child: Obx(() => ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: (c.currentPage.value + 1) / c.totalSteps,
                            minHeight: 6,
                            backgroundColor: AppColors.neutral30,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary100,
                            ),
                          ),
                        )),
                  ),
                  TextButton(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: Theme.of(ctx).cardColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          title: Text(
                            'Skip personalization?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'If you skip, Coach Albert won\'t be able to build a workout tailored specifically to your goals, schedule, and physical needs.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.neutral60,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'disclaimer_skip_note'.tr,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.neutral60,
                                  fontSize: 11.5,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                          actionsAlignment: MainAxisAlignment.center,
                          actionsOverflowAlignment: OverflowBarAlignment.center,
                          actionsPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                c.complete(context, skipped: true);
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.neutral60,
                              ),
                              child: const Text('Create my own workout'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary100,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Continue setup'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: AppColors.neutral60),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: c.pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => c.currentPage.value = i,
                children: [
                  _WelcomeStep(isDark: isDark),
                  _GoalStep(c: c, isDark: isDark),
                  _LevelStep(c: c, isDark: isDark),
                  _ScheduleStep(c: c, isDark: isDark),
                  if (c.isSignedIn) _LimitationsStep(c: c, isDark: isDark),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Obx(() {
                final isLastStep = c.currentPage.value == c.totalSteps - 1;
                final canProceed = !c.isSaving.value &&
                    (!isLastStep || c.disclaimerAccepted.value);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLastStep) ...[
                      GestureDetector(
                        onTap: () => c.disclaimerAccepted.value =
                            !c.disclaimerAccepted.value,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: c.disclaimerAccepted.value
                                  ? AppColors.primary100.withValues(alpha: 0.6)
                                  : Theme.of(context).dividerColor,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: Checkbox(
                                  value: c.disclaimerAccepted.value,
                                  activeColor: AppColors.primary100,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  onChanged: (v) =>
                                      c.disclaimerAccepted.value = v ?? false,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'disclaimer_onboarding_ack'.tr,
                                      style: const TextStyle(
                                        color: AppColors.neutral60,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    GestureDetector(
                                      onTap: () =>
                                          showHealthDisclaimerDialog(context),
                                      child: Text(
                                        'disclaimer_learn_more'.tr,
                                        style: const TextStyle(
                                          color: AppColors.primary100,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed:
                            canProceed ? () => c.nextPage(context) : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary100,
                          disabledBackgroundColor: AppColors.neutral30,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: AppColors.neutral60,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          c.currentPage.value == 0
                              ? 'Get Started'
                              : (isLastStep ? 'Finish' : 'Continue'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        );
        }),
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary100.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: AppColors.primary100,
              size: 40,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Welcome to Albert',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Let\'s set up your training profile in under a minute so Coach Albert can tailor workouts to your goals and needs.',
            style: TextStyle(
              color: AppColors.neutral60,
              fontSize: 15.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalStep extends StatelessWidget {
  const _GoalStep({required this.c, required this.isDark});
  final OnboardingController c;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What is your main goal?',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Coach Albert uses this to tailor your workouts.',
            style: TextStyle(color: AppColors.neutral60, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Obx(() => Column(
                children: c.availableGoals.map((g) {
                  final selected = c.selectedGoal.value == g;
                  return _OptionTile(
                    label: g,
                    selected: selected,
                    isDark: isDark,
                    onTap: () => c.selectedGoal.value = g,
                  );
                }).toList(),
              )),
          Obx(() {
            if (c.selectedGoal.value != 'Sport preparation') {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Text(
                  'Which sport?',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: OnboardingController.sports.map((s) {
                    final selected = c.selectedSport.value == s;
                    return ChoiceChip(
                      label: Text(s),
                      selected: selected,
                      selectedColor: AppColors.primary100,
                      labelStyle: TextStyle(
                        color: selected
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.black87),
                      ),
                      onSelected: (_) => c.selectedSport.value = s,
                    );
                  }).toList(),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _LevelStep extends StatelessWidget {
  const _LevelStep({required this.c, required this.isDark});
  final OnboardingController c;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Your training experience',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 24),
          Obx(() => Column(
                children: OnboardingController.levels.map((lvl) {
                  return _OptionTile(
                    label: lvl,
                    selected: c.selectedLevel.value == lvl,
                    isDark: isDark,
                    onTap: () => c.selectedLevel.value = lvl,
                  );
                }).toList(),
              )),
        ],
      ),
    );
  }
}

class _ScheduleStep extends StatelessWidget {
  const _ScheduleStep({required this.c, required this.isDark});
  final OnboardingController c;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Schedule & equipment',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          Obx(() => Text(
                'Days per week: ${c.daysPerWeek.value}',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              )),
          Obx(() => Slider(
                value: c.daysPerWeek.value.toDouble(),
                min: 2,
                max: 6,
                divisions: 4,
                activeColor: AppColors.primary100,
                onChanged: (v) => c.daysPerWeek.value = v.round(),
              )),
          const SizedBox(height: 12),
          Obx(() => Text(
                'Session duration: ${c.sessionMinutes.value} min',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              )),
          const SizedBox(height: 8),
          Obx(() => Wrap(
                spacing: 8,
                children: [30, 45, 60, 90].map((mins) {
                  final selected = c.sessionMinutes.value == mins;
                  return ChoiceChip(
                    label: Text('$mins min'),
                    selected: selected,
                    selectedColor: AppColors.primary100,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                    onSelected: (_) => c.sessionMinutes.value = mins,
                  );
                }).toList(),
              )),
          const SizedBox(height: 20),
          Obx(() => Column(
                children: OnboardingController.places.map((p) {
                  return _OptionTile(
                    label: p,
                    selected: c.selectedPlace.value == p,
                    isDark: isDark,
                    onTap: () => c.selectedPlace.value = p,
                  );
                }).toList(),
              )),
        ],
      ),
    );
  }
}

class _LimitationsStep extends StatelessWidget {
  const _LimitationsStep({required this.c, required this.isDark});
  final OnboardingController c;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Any injuries or limitations?',
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'We will keep these in mind when suggesting exercises.',
            style: TextStyle(color: AppColors.neutral60, fontSize: 14),
          ),
          const SizedBox(height: 20),
          Obx(() => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: OnboardingController.limitationOptions.map((item) {
                  final selected = c.selectedLimitations.contains(item);
                  return FilterChip(
                    label: Text(item),
                    selected: selected,
                    selectedColor: AppColors.primary100,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.black87),
                    ),
                    onSelected: (_) => c.toggleLimitation(item),
                  );
                }).toList(),
              )),
          const SizedBox(height: 20),
          TextField(
            controller: c.limitationNoteController,
            maxLines: 3,
            style: TextStyle(color: isDark ? Colors.white : Colors.black),
            decoration: InputDecoration(
              hintText: 'Optional details (e.g. avoid deep knee flexion)...',
              hintStyle: const TextStyle(color: AppColors.neutral60),
              filled: true,
              fillColor: Theme.of(context).cardColor,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary100.withValues(alpha: 0.14)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? AppColors.primary100
                : Theme.of(context).dividerColor,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle,
                  color: AppColors.primary100, size: 20),
          ],
        ),
      ),
    );
  }
}
