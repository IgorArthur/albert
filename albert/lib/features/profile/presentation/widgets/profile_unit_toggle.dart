import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Metric / Imperial segmented toggle pair.
class ProfileUnitToggle extends StatelessWidget {
  const ProfileUnitToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ProfileController.to;

    return Obx(() {
      final metric = c.isMetric.value;
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.trackBg(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Row(
          children: [
            _UnitSegment(
              label: 'profile_metric'.tr,
              selected: metric,
              onTap: () => c.toggleUnit(true),
            ),
            const SizedBox(width: 4),
            _UnitSegment(
              label: 'profile_imperial'.tr,
              selected: !metric,
              onTap: () => c.toggleUnit(false),
            ),
          ],
        ),
      );
    });
  }
}

class _UnitSegment extends StatelessWidget {
  const _UnitSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Outer r=14, pad=4 -> concentric inner r=10
    return Expanded(
      child: GestureDetector(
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
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ).captionBold(
              color: selected
                  ? AppColors.textPrimary(context)
                  : AppColors.textMuted(context),
            ),
          ),
        ),
      ),
    );
  }
}
