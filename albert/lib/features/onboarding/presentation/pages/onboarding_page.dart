import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/disclaimer/health_disclaimer_dialog.dart';
import '../controllers/onboarding_controller.dart';

String _goalDisplay(String canonical) {
  switch (canonical) {
    case 'Lose weight':
      return 'ob_goal_lose_weight'.tr;
    case 'Gain muscle mass':
      return 'ob_goal_gain_muscle'.tr;
    case 'Strength':
      return 'ob_goal_strength'.tr;
    case 'Sport preparation':
      return 'ob_goal_sport'.tr;
    case 'General fitness':
      return 'ob_goal_general'.tr;
    default:
      return canonical;
  }
}

String _sportDisplay(String canonical) {
  switch (canonical) {
    case 'Running':
      return 'ob_sport_running'.tr;
    case 'Cycling':
      return 'ob_sport_cycling'.tr;
    case 'Swimming':
      return 'ob_sport_swimming'.tr;
    case 'Football/Soccer':
      return 'ob_sport_football'.tr;
    case 'Basketball':
      return 'ob_sport_basketball'.tr;
    case 'Tennis/Padel':
      return 'ob_sport_tennis'.tr;
    case 'Martial Arts/Boxing':
      return 'ob_sport_martial'.tr;
    case 'CrossFit':
      return 'ob_sport_crossfit'.tr;
    case 'Climbing':
      return 'ob_sport_climbing'.tr;
    case 'Other':
      return 'ob_sport_other'.tr;
    default:
      return canonical;
  }
}

String _levelDisplay(String canonical) {
  switch (canonical) {
    case 'Beginner':
      return 'ob_level_beginner'.tr;
    case 'Intermediate':
      return 'ob_level_intermediate'.tr;
    case 'Advanced':
      return 'ob_level_advanced'.tr;
    default:
      return canonical;
  }
}

String _placeDisplay(String canonical) {
  switch (canonical) {
    case 'Full Gym':
      return 'ob_place_gym'.tr;
    case 'Home (Dumbbells/Bands)':
      return 'ob_place_home'.tr;
    case 'Bodyweight':
      return 'ob_place_bodyweight'.tr;
    default:
      return canonical;
  }
}

String _limitDisplay(String canonical) {
  switch (canonical) {
    case 'None':
      return 'ob_limit_none'.tr;
    case 'Knee':
      return 'ob_limit_knee'.tr;
    case 'Lower back':
      return 'ob_limit_back'.tr;
    case 'Shoulder':
      return 'ob_limit_shoulder'.tr;
    case 'Wrist/Elbow':
      return 'ob_limit_wrist'.tr;
    case 'Mobility/Wheelchair':
      return 'ob_limit_mobility'.tr;
    default:
      return canonical;
  }
}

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
                      'ob_guest_ready_title'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'ob_guest_ready_sub'.tr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.primary100,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'ob_guest_ready_reminder'.tr,
                              style: const TextStyle(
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
                        child: Text(
                          'ob_continue_home'.tr,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => c.goToLogin(context),
                      child: Text(
                        'ob_signin_now'.tr,
                        style: const TextStyle(color: AppColors.neutral60),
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
                      'ob_generating_title'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'ob_generating_sub'.tr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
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
                              'ob_skip_title'.tr,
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
                                Text(
                                  'ob_skip_body'.tr,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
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
                            actionsOverflowAlignment:
                                OverflowBarAlignment.center,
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
                                child: Text('ob_skip_create_own'.tr),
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
                                child: Text('ob_skip_continue'.tr),
                              ),
                            ],
                          ),
                        );
                      },
                      child: Text(
                        'ob_skip_btn'.tr,
                        style: const TextStyle(color: AppColors.neutral60),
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
                                    ? AppColors.primary100
                                        .withValues(alpha: 0.6)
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                ? 'ob_btn_get_started'.tr
                                : (isLastStep
                                    ? 'ob_btn_finish'.tr
                                    : 'ob_btn_continue'.tr),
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
            'ob_welcome_title'.tr,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'ob_welcome_sub'.tr,
            style: const TextStyle(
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
            'ob_goal_title'.tr,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ob_goal_sub'.tr,
            style: const TextStyle(color: AppColors.neutral60, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Obx(() => Column(
                children: c.availableGoals.map((g) {
                  final selected = c.selectedGoal.value == g;
                  return _OptionTile(
                    label: _goalDisplay(g),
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
                  'ob_sport_label'.tr,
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
                      label: Text(_sportDisplay(s)),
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
            'ob_level_title'.tr,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ob_level_sub'.tr,
            style: const TextStyle(color: AppColors.neutral60, fontSize: 14),
          ),
          const SizedBox(height: 24),
          Obx(() => Column(
                children: OnboardingController.levels.map((lvl) {
                  return _OptionTile(
                    label: _levelDisplay(lvl),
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
            'ob_schedule_title'.tr,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 20),
          Obx(() => Text(
                'ob_days_per_week'
                    .trParams({'days': '${c.daysPerWeek.value}'}),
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
                'ob_session_duration'
                    .trParams({'mins': '${c.sessionMinutes.value}'}),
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
                    label: Text('ob_mins_chip'.trParams({'mins': '$mins'})),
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
                    label: _placeDisplay(p),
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
            'ob_limits_title'.tr,
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ob_limits_sub'.tr,
            style: const TextStyle(color: AppColors.neutral60, fontSize: 14),
          ),
          const SizedBox(height: 20),
          Obx(() => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: OnboardingController.limitationOptions.map((item) {
                  final selected = c.selectedLimitations.contains(item);
                  return FilterChip(
                    label: Text(_limitDisplay(item)),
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
              hintText: 'ob_limits_hint'.tr,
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
