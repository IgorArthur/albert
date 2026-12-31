import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/disclaimer/health_disclaimer_dialog.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../controllers/onboarding_controller.dart';
import '../widgets/basic_profile_gate_view.dart';
import '../widgets/language_gate_view.dart';
import '../widgets/manual_disclaimer_view.dart';
import '../widgets/plan_choice_gate_view.dart';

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
    final isDark = AppColors.isDark(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Obx(() {
          if (c.guestPlanReady.value && !c.isSignedIn) {
            return Center(
              child: SingleChildScrollView(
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
                    ).headline(color: AppColors.textPrimary(context)),
                    const SizedBox(height: 10),
                    Text(
                      'ob_guest_ready_sub'.tr,
                      textAlign: TextAlign.center,
                    ).body2(color: AppColors.textMuted(context)),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary100.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.accentText(context),
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'ob_guest_ready_reminder'.tr,
                            ).caption(color: AppColors.textMuted(context)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => c.finishGuestOnboarding(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary100,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 52),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'ob_continue_home'.tr,
                        ).body1Bold(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => c.goToLogin(context),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      child: Text(
                        'ob_signin_now'.tr,
                      ).body2Bold(color: AppColors.textMuted(context)),
                    ),
                  ],
                ),
              ),
            );
          }
          if (c.isSaving.value) {
            final disableAnimations = MediaQuery.disableAnimationsOf(context);
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: AppColors.primary100,
                      strokeWidth: 2.5,
                      backgroundColor: AppColors.trackBg(context),
                      value: disableAnimations ? 0.72 : null,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'ob_generating_title'.tr,
                      textAlign: TextAlign.center,
                    ).subtitle1(color: AppColors.textPrimary(context)),
                    const SizedBox(height: 10),
                    Text(
                      'ob_generating_sub'.tr,
                      textAlign: TextAlign.center,
                    ).body2(color: AppColors.textMuted(context)),
                  ],
                ),
              ),
            );
          }
          if (c.phase.value == OnboardingPhase.language) {
            return LanguageGateView(controller: c);
          }
          if (c.phase.value == OnboardingPhase.welcome) {
            return Column(
              children: [
                const Expanded(child: _WelcomeStep()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: c.proceedFromWelcome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary100,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 52),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text('ob_btn_get_started'.tr)
                          .body1Bold(color: Colors.white),
                    ),
                  ),
                ),
              ],
            );
          }
          if (c.phase.value == OnboardingPhase.basicProfile) {
            return BasicProfileGateView(controller: c);
          }
          if (c.phase.value == OnboardingPhase.planChoice) {
            return PlanChoiceGateView(controller: c);
          }
          if (c.phase.value == OnboardingPhase.manualDisclaimer) {
            return ManualDisclaimerView(controller: c);
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Row(
                  children: [
                    Obx(() => IconButton(
                          onPressed: c.currentPage.value > 0
                              ? () => c.previousPage(context)
                              : c.backToPlanChoice,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: AppColors.textPrimary(context),
                            size: 20,
                          ),
                        )),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Obx(
                        () => Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'ob_step_counter'.trParams({
                                'current': '${c.currentPage.value + 1}',
                                'total': '${c.totalSteps}',
                              }),
                              textAlign: TextAlign.center,
                            ).captionBold(
                              color: AppColors.textMuted(context),
                              tabular: true,
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (c.currentPage.value + 1) / c.totalSteps,
                                minHeight: 6,
                                backgroundColor: AppColors.trackBg(context),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary100,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => _showSkipDialog(context, c),
                      child: Text(
                        'ob_skip_btn'.tr,
                      ).body2Bold(color: AppColors.textMuted(context)),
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
                    _GoalStep(c: c),
                    _LevelStep(c: c),
                    _ScheduleStep(c: c),
                    if (c.isSignedIn) _LimitationsStep(c: c),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Obx(() {
                  final isLastStep = c.currentPage.value == c.totalSteps - 1;
                  final isGoalStep = c.currentPage.value == 0;
                  final goalValid = !isGoalStep || c.isGoalStepValid;
                  final canProceed = !c.isSaving.value &&
                      goalValid &&
                      (!isLastStep || c.disclaimerAccepted.value);

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLastStep) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: c.disclaimerAccepted.value
                                  ? AppColors.primary100.withValues(alpha: 0.6)
                                  : AppColors.hairline(context),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Independent >=48x48 Checkbox toggle zone
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => c.disclaimerAccepted.value =
                                    !c.disclaimerAccepted.value,
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(minHeight: 48),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      4,
                                      8,
                                      14,
                                      4,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 48,
                                          height: 48,
                                          child: Center(
                                            child: Checkbox(
                                              value: c.disclaimerAccepted.value,
                                              activeColor: AppColors.primary100,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(5),
                                              ),
                                              onChanged: (v) =>
                                                  c.disclaimerAccepted.value =
                                                      v ?? false,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            'disclaimer_onboarding_ack'.tr,
                                          ).caption(
                                            color: AppColors.textMuted(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              // Independent >=48x48 "Read full notice" button (not nested inside Checkbox GestureDetector)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 44,
                                  right: 12,
                                  bottom: 4,
                                ),
                                child: TextButton(
                                  onPressed: () =>
                                      showHealthDisclaimerDialog(context),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    alignment: Alignment.centerLeft,
                                  ),
                                  child: Text(
                                    'disclaimer_learn_more'.tr,
                                  ).captionBold(
                                    color: AppColors.accentText(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              canProceed ? () => c.nextPage(context) : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary100,
                            disabledBackgroundColor: isDark
                                ? AppColors.surfaceLight
                                : const Color(0xFFE6E0D8),
                            foregroundColor: Colors.white,
                            disabledForegroundColor:
                                AppColors.textMuted(context),
                            minimumSize: const Size(double.infinity, 52),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 14,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            isLastStep
                                ? 'ob_btn_finish'.tr
                                : 'ob_btn_continue'.tr,
                          ).body1Bold(
                            color: canProceed
                                ? Colors.white
                                : AppColors.textMuted(context),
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

  void _showSkipDialog(BuildContext context, OnboardingController c) {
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
        ).subtitle1(color: AppColors.textPrimary(ctx)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ob_skip_body'.tr,
              textAlign: TextAlign.center,
            ).body2(color: AppColors.textMuted(ctx)),
            const SizedBox(height: 12),
            Text(
              'disclaimer_skip_note'.tr,
              textAlign: TextAlign.center,
            ).caption(color: AppColors.textMuted(ctx)),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowAlignment: OverflowBarAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              c.chooseCreateOwnPlan();
            },
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AppColors.textMuted(ctx),
            ),
            child: Text('ob_skip_create_own'.tr)
                .body2Bold(color: AppColors.textMuted(ctx)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary100,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child:
                Text('ob_skip_continue'.tr).body2Bold(color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _WelcomeStep extends StatelessWidget {
  const _WelcomeStep();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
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
            Text('ob_welcome_title'.tr)
                .display(color: AppColors.textPrimary(context)),
            const SizedBox(height: 12),
            Text('ob_welcome_sub'.tr)
                .body1(color: AppColors.textMuted(context)),
          ],
        ),
      ),
    );
  }
}

class _GoalStep extends StatelessWidget {
  const _GoalStep({required this.c});
  final OnboardingController c;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ob_goal_title'.tr)
              .headline(color: AppColors.textPrimary(context)),
          const SizedBox(height: 8),
          Text('ob_goal_sub'.tr).body2(color: AppColors.textMuted(context)),
          const SizedBox(height: 24),
          Obx(() => Column(
                children: c.availableGoals.map((g) {
                  final selected = c.selectedGoal.value == g;
                  return _OptionTile(
                    label: _goalDisplay(g),
                    selected: selected,
                    onTap: () => c.selectGoal(g),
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
                Text('ob_sport_label'.tr)
                    .subtitle2(color: AppColors.textPrimary(context)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: OnboardingController.sports.map((s) {
                    final selected = c.selectedSport.value == s;
                    return ChoiceChip(
                      label: Text(_sportDisplay(s)).body2Bold(
                        color: selected
                            ? Colors.white
                            : AppColors.textPrimary(context),
                      ),
                      selected: selected,
                      selectedColor: AppColors.primary100,
                      backgroundColor: Theme.of(context).cardColor,
                      side: BorderSide(
                        color: selected
                            ? AppColors.primary100
                            : AppColors.hairline(context),
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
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
  const _LevelStep({required this.c});
  final OnboardingController c;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ob_level_title'.tr)
              .headline(color: AppColors.textPrimary(context)),
          const SizedBox(height: 8),
          Text('ob_level_sub'.tr).body2(color: AppColors.textMuted(context)),
          const SizedBox(height: 24),
          Obx(() => Column(
                children: OnboardingController.levels.map((lvl) {
                  return _OptionTile(
                    label: _levelDisplay(lvl),
                    selected: c.selectedLevel.value == lvl,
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
  const _ScheduleStep({required this.c});
  final OnboardingController c;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ob_schedule_title'.tr)
              .headline(color: AppColors.textPrimary(context)),
          const SizedBox(height: 20),
          Obx(
            () => Text(
              'ob_days_per_week'.trParams({'days': '${c.daysPerWeek.value}'}),
            ).body1Bold(
              color: AppColors.textPrimary(context),
              tabular: true,
            ),
          ),
          Obx(
            () => Slider(
              value: c.daysPerWeek.value.toDouble(),
              min: 2,
              max: 6,
              divisions: 4,
              activeColor: AppColors.primary100,
              inactiveColor: AppColors.trackBg(context),
              onChanged: (v) => c.daysPerWeek.value = v.round(),
            ),
          ),
          const SizedBox(height: 12),
          Obx(
            () => Text(
              'ob_session_duration'
                  .trParams({'mins': '${c.sessionMinutes.value}'}),
            ).body1Bold(
              color: AppColors.textPrimary(context),
              tabular: true,
            ),
          ),
          const SizedBox(height: 10),
          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [30, 45, 60, 90].map((mins) {
                final selected = c.sessionMinutes.value == mins;
                return ChoiceChip(
                  label: Text('ob_mins_chip'.trParams({'mins': '$mins'}))
                      .body2Bold(
                    color: selected
                        ? Colors.white
                        : AppColors.textPrimary(context),
                    tabular: true,
                  ),
                  selected: selected,
                  selectedColor: AppColors.primary100,
                  backgroundColor: Theme.of(context).cardColor,
                  side: BorderSide(
                    color: selected
                        ? AppColors.primary100
                        : AppColors.hairline(context),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => c.sessionMinutes.value = mins,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Obx(
            () => Column(
              children: OnboardingController.places.map((p) {
                return _OptionTile(
                  label: _placeDisplay(p),
                  selected: c.selectedPlace.value == p,
                  onTap: () => c.selectedPlace.value = p,
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitationsStep extends StatelessWidget {
  const _LimitationsStep({required this.c});
  final OnboardingController c;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ob_limits_title'.tr)
              .headline(color: AppColors.textPrimary(context)),
          const SizedBox(height: 8),
          Text('ob_limits_sub'.tr).body2(color: AppColors.textMuted(context)),
          const SizedBox(height: 20),
          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: OnboardingController.limitationOptions.map((item) {
                final selected = c.selectedLimitations.contains(item);
                return FilterChip(
                  label: Text(_limitDisplay(item)).body2Bold(
                    color: selected
                        ? Colors.white
                        : AppColors.textPrimary(context),
                  ),
                  selected: selected,
                  selectedColor: AppColors.primary100,
                  checkmarkColor: Colors.white,
                  backgroundColor: Theme.of(context).cardColor,
                  side: BorderSide(
                    color: selected
                        ? AppColors.primary100
                        : AppColors.hairline(context),
                  ),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => c.toggleLimitation(item),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 24),
          Text('ob_limits_note_label'.tr).body2Bold(
            color: AppColors.textPrimary(context),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: c.limitationNoteController,
            maxLines: 3,
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 14 * TextSizeManager.currentSize.scale,
              height: 1.5,
              color: AppColors.textPrimary(context),
            ),
            decoration: InputDecoration(
              hintText: 'ob_limits_hint'.tr,
              hintStyle: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 14 * TextSizeManager.currentSize.scale,
                color: AppColors.textMuted(context),
              ),
              filled: true,
              fillColor: AppColors.inputFill(context),
              contentPadding: const EdgeInsets.all(14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.hairline(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: AppColors.hairline(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.primary100,
                  width: 1.5,
                ),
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
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary100.withValues(alpha: 0.14)
                : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  selected ? AppColors.primary100 : AppColors.hairline(context),
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: selected
                    ? Text(label)
                        .body1Bold(color: AppColors.textPrimary(context))
                    : Text(label).body1(color: AppColors.textPrimary(context)),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary100,
                  size: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
