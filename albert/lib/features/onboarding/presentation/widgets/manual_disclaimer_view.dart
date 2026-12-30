import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';

class ManualDisclaimerView extends StatelessWidget {
  const ManualDisclaimerView({super.key, required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 20, 8),
          child: Row(
            children: [
              IconButton(
                onPressed: controller.backToPlanChoice,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColors.textPrimary(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text('disclaimer_modal_title'.tr).subtitle1(
                  color: AppColors.textPrimary(context),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DisclaimerPointCard(
                  icon: Icons.fitness_center_rounded,
                  title: 'disclaimer_modal_p1_title'.tr,
                  body: 'disclaimer_modal_p1_body'.tr,
                ),
                const SizedBox(height: 12),
                _DisclaimerPointCard(
                  icon: Icons.medical_information_outlined,
                  title: 'disclaimer_modal_p2_title'.tr,
                  body: 'disclaimer_modal_p2_body'.tr,
                ),
                const SizedBox(height: 12),
                _DisclaimerPointCard(
                  icon: Icons.restaurant_outlined,
                  title: 'disclaimer_modal_p3_title'.tr,
                  body: 'disclaimer_modal_p3_body'.tr,
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Obx(() {
            final accepted = controller.disclaimerAccepted.value;
            final canConfirm = accepted && !controller.isSaving.value;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () =>
                        controller.disclaimerAccepted.value = !accepted,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accepted
                              ? AppColors.primary100
                              : AppColors.hairline(context),
                          width: accepted ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Checkbox(
                                value: accepted,
                                activeColor: AppColors.primary100,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                onChanged: (v) => controller
                                    .disclaimerAccepted.value = v ?? false,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text('onboarding_disclaimer_checkbox'.tr)
                                .body2(color: AppColors.textPrimary(context)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: canConfirm
                        ? () => controller.complete(context, skipped: true)
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary100,
                      disabledBackgroundColor: isDark
                          ? AppColors.surfaceLight
                          : const Color(0xFFE6E0D8),
                      foregroundColor: Colors.white,
                      disabledForegroundColor: AppColors.textMuted(context),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text('onboarding_disclaimer_cta'.tr).body1Bold(
                      color: canConfirm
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
  }
}

class _DisclaimerPointCard extends StatelessWidget {
  const _DisclaimerPointCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.hairline(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary100.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 18,
              color: AppColors.accentText(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title).body2Bold(color: AppColors.textPrimary(context)),
                const SizedBox(height: 4),
                Text(body).body2(color: AppColors.textMuted(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
