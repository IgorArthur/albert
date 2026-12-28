import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

Future<void> showHealthDisclaimerDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Theme.of(ctx).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primary100.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.health_and_safety_rounded,
                color: AppColors.primary100,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'disclaimer_modal_title'.tr,
              textAlign: TextAlign.center,
            ).subtitle1(color: AppColors.textPrimary(ctx)),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _DisclaimerSection(
                      icon: Icons.fitness_center_rounded,
                      title: 'disclaimer_modal_p1_title'.tr,
                      body: 'disclaimer_modal_p1_body'.tr,
                    ),
                    const SizedBox(height: 14),
                    _DisclaimerSection(
                      icon: Icons.medical_services_outlined,
                      title: 'disclaimer_modal_p2_title'.tr,
                      body: 'disclaimer_modal_p2_body'.tr,
                    ),
                    const SizedBox(height: 14),
                    _DisclaimerSection(
                      icon: Icons.info_outline_rounded,
                      title: 'disclaimer_modal_p3_title'.tr,
                      body: 'disclaimer_modal_p3_body'.tr,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary100,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'disclaimer_modal_close'.tr,
                ).body1Bold(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DisclaimerSection extends StatelessWidget {
  const _DisclaimerSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: AppColors.accentText(context)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title).body2Bold(color: AppColors.textPrimary(context)),
              const SizedBox(height: 3),
              Text(body).caption(color: AppColors.textMuted(context)),
            ],
          ),
        ),
      ],
    );
  }
}
