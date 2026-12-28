import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The top card showing avatar, name, email, level, streak and XP.
class ProfileSummaryCard extends StatelessWidget {
  const ProfileSummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = ProfileController.to;

    return Obx(
      () => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Concentric avatar bubble: outer r=24, pad=20 -> inner r=12 (max(4, 12))
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.hairline(context)),
              ),
              alignment: Alignment.center,
              child: c.photoUrl.value.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.network(
                        c.photoUrl.value,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Text(
                          c.selectedAvatar.value,
                          style: const TextStyle(fontSize: 28),
                        ),
                      ),
                    )
                  : Text(
                      c.selectedAvatar.value,
                      style: const TextStyle(fontSize: 28),
                    ),
            ),
            const SizedBox(width: 16),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.displayName.value,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ).subtitle1(color: AppColors.textPrimary(context)),
                  const SizedBox(height: 2),
                  Text(
                    c.emailSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ).caption(color: AppColors.textMuted(context)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.emoji_events_rounded,
                            color: AppColors.accentText(context),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(c.levelLabel).captionBold(
                            color: AppColors.accentText(context),
                            tabular: true,
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            color: AppColors.textMuted(context),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(c.streakLabel).captionBold(
                            color: AppColors.textMuted(context),
                            tabular: true,
                          ),
                        ],
                      ),
                      Text(c.xpLabel).captionBold(
                        color: AppColors.textMuted(context),
                        tabular: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
