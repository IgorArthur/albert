import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../controllers/onboarding_controller.dart';

/// First onboarding gate: lets the user choose Portuguese (BR) or English (US)
/// and applies the locale immediately so the rest of onboarding translates live.
class LanguageGateView extends StatelessWidget {
  const LanguageGateView({super.key, required this.controller});

  final OnboardingController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final selected = controller.selectedLanguage.value;

      return Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primary100.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.language_rounded,
                        color: AppColors.primary100,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'ob_lang_title'.tr,
                      textAlign: TextAlign.center,
                    ).display(color: AppColors.textPrimary(context)),
                    const SizedBox(height: 8),
                    Text(
                      'ob_lang_sub'.tr,
                      textAlign: TextAlign.center,
                    ).body2(color: AppColors.textMuted(context)),
                    const SizedBox(height: 32),
                    _LanguageOptionCard(
                      flag: '🇧🇷',
                      title: 'Português (Brasil)',
                      subtitle: 'pt-BR',
                      selected: selected == 'pt',
                      onTap: () => controller.selectLanguage('pt'),
                    ),
                    const SizedBox(height: 12),
                    _LanguageOptionCard(
                      flag: '🇺🇸',
                      title: 'English (US)',
                      subtitle: 'en-US',
                      selected: selected == 'en',
                      onTap: () => controller.selectLanguage('en'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: controller.proceedFromLanguage,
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
                child: Text('ob_lang_continue'.tr)
                    .body1Bold(color: Colors.white),
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.flag,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String flag;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surface = selected
        ? AppColors.primary100.withValues(alpha: 0.10)
        : AppColors.cardSurface(context);
    final borderColor =
        selected ? AppColors.primary100 : AppColors.hairline(context);

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: borderColor,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Text(flag, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title).body1Bold(
                      color: AppColors.textPrimary(context),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle).caption(
                      color: AppColors.textMuted(context),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected
                    ? AppColors.primary100
                    : AppColors.textMuted(context),
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
