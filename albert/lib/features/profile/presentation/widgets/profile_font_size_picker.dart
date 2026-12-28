import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ProfileFontSizePicker extends StatelessWidget {
  const ProfileFontSizePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ProfileController.to;

    return Obx(() {
      final current = c.textSize.value;
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.trackBg(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Row(
          children: [
            _SizeOption(
              size: TextSize.small,
              label: 'profile_compact'.tr,
              letterFontSize: 15,
              current: current,
            ),
            const SizedBox(width: 4),
            _SizeOption(
              size: TextSize.normal,
              label: 'profile_standard'.tr,
              letterFontSize: 18,
              current: current,
            ),
            const SizedBox(width: 4),
            _SizeOption(
              size: TextSize.large,
              label: 'profile_better_viz'.tr,
              letterFontSize: 21,
              current: current,
            ),
          ],
        ),
      );
    });
  }
}

class _SizeOption extends StatelessWidget {
  const _SizeOption({
    required this.size,
    required this.label,
    required this.letterFontSize,
    required this.current,
  });

  final TextSize size;
  final String label;
  final double letterFontSize;
  final TextSize current;

  @override
  Widget build(BuildContext context) {
    final isSelected = size == current;

    // Outer r=14, pad=4 -> concentric inner r=10
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => ProfileController.to.setTextSize(size),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.surfaceElevated(context)
                  : AppColors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: isSelected
                  ? Border.all(color: AppColors.hairline(context))
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Aa',
                  style: TextStyle(
                    fontFamily: 'Montserrat',
                    fontSize: letterFontSize,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: isSelected
                        ? AppColors.textPrimary(context)
                        : AppColors.textMuted(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ).captionBold(
                  color: isSelected
                      ? AppColors.textPrimary(context)
                      : AppColors.textMuted(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
