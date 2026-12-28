import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';

/// A labelled text-field used throughout the profile form sections.
class ProfileTextField extends StatelessWidget {
  const ProfileTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint = '',
    this.keyboardType = TextInputType.text,
    this.enabled = true,
    this.tabular = false,
  });

  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final bool enabled;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final fillColor = enabled
        ? AppColors.inputFill(context)
        : (isDark ? AppColors.background : const Color(0xFFE6E0D8));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label).body2Bold(
          color: enabled
              ? AppColors.textPrimary(context)
              : AppColors.textMuted(context),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          enabled: enabled,
          style: TextStyle(
            fontFamily: 'Montserrat',
            fontSize: 15 * TextSizeManager.currentSize.scale,
            height: 1.38,
            color: enabled
                ? AppColors.textPrimary(context)
                : AppColors.textMuted(context),
            fontFeatures:
                tabular ? const [FontFeature.tabularFigures()] : null,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: fillColor,
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 15 * TextSizeManager.currentSize.scale,
              color: AppColors.textMuted(context),
              fontFeatures:
                  tabular ? const [FontFeature.tabularFigures()] : null,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.hairline(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: AppColors.hairline(context)),
            ),
            disabledBorder: OutlineInputBorder(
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
    );
  }
}
