import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class _LangOption {
  const _LangOption({
    required this.code,
    required this.label,
    required this.flag,
  });

  final String code;
  final String label;
  final String flag;
}

const _kLanguages = [
  _LangOption(code: 'en', label: 'English', flag: '🇺🇸'),
  _LangOption(code: 'pt', label: 'Português', flag: '🇧🇷'),
];

/// Segmented 2-option language control matching [ProfileUnitToggle].
class ProfileLanguageSelector extends StatelessWidget {
  const ProfileLanguageSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ProfileController.to;

    return Obx(() {
      final currentCode = c.language.value;
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.trackBg(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Row(
          children: [
            for (int i = 0; i < _kLanguages.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: _LanguageSegment(
                  option: _kLanguages[i],
                  selected: _kLanguages[i].code == currentCode,
                  onTap: () => c.setLanguage(_kLanguages[i].code),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _LanguageSegment extends StatelessWidget {
  const _LanguageSegment({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _LangOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Outer r=14, pad=4 -> concentric inner r=10
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.surfaceElevated(context)
                : AppColors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: selected
                ? Border.all(color: AppColors.hairline(context))
                : null,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(option.flag, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ).captionBold(
                  color: selected
                      ? AppColors.textPrimary(context)
                      : AppColors.textMuted(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
