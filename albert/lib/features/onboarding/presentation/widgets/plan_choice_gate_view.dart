import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';

/// Step after Basic Profile Gate — asks a clear Yes/No question aligned with
/// Albert's 1-on-1 personal trainer voice:
///   "Want Albert to build your workout plan?"
/// with one visually prominent primary choice (Von Restorff) and one calm
/// manual alternative.
class PlanChoiceGateView extends StatelessWidget {
  const PlanChoiceGateView({super.key, required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 20, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: controller.backToBasicProfile,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textPrimary(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: 0.66,
                    minHeight: 5,
                    backgroundColor: AppColors.trackBg(context),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary100,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Obx(() {
              final selected = controller.selectedPlanChoice.value;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('onboarding_choice_title'.tr)
                      .headline(color: AppColors.textPrimary(context)),
                  const SizedBox(height: 8),
                  Text('onboarding_choice_subtitle'.tr)
                      .body2(color: AppColors.textMuted(context)),
                  const SizedBox(height: 28),
                  _ChoiceCard(
                    title: 'onboarding_choice_build_title'.tr,
                    description: 'onboarding_choice_build_desc'.tr,
                    badge: 'onboarding_choice_recommended'.tr,
                    icon: Icons.fitness_center_rounded,
                    isSelected: selected == 'build',
                    onTap: () => controller.selectPlanChoice('build'),
                  ),
                  const SizedBox(height: 12),
                  _ChoiceCard(
                    title: 'onboarding_choice_manual_title'.tr,
                    description: 'onboarding_choice_manual_desc'.tr,
                    icon: Icons.edit_note_rounded,
                    isSelected: selected == 'manual',
                    onTap: () => controller.selectPlanChoice('manual'),
                  ),
                ],
              );
            }),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: controller.proceedFromPlanChoice,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary100,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text('onboarding_choice_continue'.tr)
                  .body1Bold(color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String description;
  final String? badge;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bgColor = isSelected
        ? AppColors.primary100.withValues(alpha: isDark ? 0.12 : 0.08)
        : Theme.of(context).cardColor;

    // Concentric radii: outer r=18, pad=18 -> inner icon r=10 (floor 0.5 * 18 = 9)
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary100.withValues(alpha: 0.9)
                  : AppColors.hairline(context),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary100
                      : AppColors.surfaceElevated(context),
                  borderRadius: BorderRadius.circular(10),
                  border: isSelected
                      ? null
                      : Border.all(color: AppColors.hairline(context)),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: isSelected
                      ? Colors.white
                      : AppColors.textMuted(context),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(title).subtitle2(
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary100
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(badge!).captionBold(
                              color: AppColors.accentText(context),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(description).body2(
                      color: AppColors.textMuted(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                isSelected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: isSelected
                    ? AppColors.primary100
                    : AppColors.textMuted(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
