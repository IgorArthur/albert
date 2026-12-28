import 'package:albert/features/home/presentation/getx/home_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/widgets/tactile_press.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CoachAlbertCard extends StatelessWidget {
  const CoachAlbertCard({super.key});

  @override
  Widget build(BuildContext context) {
    return TactilePress(
      scale: 0.985,
      onTap: () => HomeController.to.openCoach(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: double.infinity,
          minHeight: 76,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.hairline(context)),
          ),
          child: Row(
            children: [
              // Concentric icon container: outer r=22, pad=16 -> inner r=11
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated(context),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppColors.hairline(context)),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppColors.textPrimary(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'home_coach_albert'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ).subtitle2(color: AppColors.textPrimary(context)),
                    const SizedBox(height: 2),
                    Text(
                      'home_ask'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ).caption(color: AppColors.textMuted(context)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted(context),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
