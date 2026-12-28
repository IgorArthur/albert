import 'package:albert/features/home/presentation/getx/home_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/go_router/files/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

class LevelCard extends StatelessWidget {
  const LevelCard({super.key});

  static const Cubic _progressCurve = Cubic(0.77, 0.0, 0.175, 1.0);

  @override
  Widget build(BuildContext context) {
    final controller = HomeController.to;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return Obx(() {
      final xpFraction = controller.maxXp > 0
          ? (controller.currentXp / controller.maxXp).clamp(0.0, 1.0)
          : 0.0;

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.go(Routes.progressPage),
        child: Container(
          padding: const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.hairline(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column: Level and baseline-aligned XP Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('home_level'.tr.toUpperCase()).overline(
                          color: AppColors.textMuted(context),
                        ),
                        const SizedBox(height: 4),
                        Text('${controller.level}').display(
                          color: AppColors.textPrimary(context),
                          tabular: true,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Flexible(
                              child: Text(
                                '${controller.currentXp} / ${controller.maxXp}',
                              ).body2Bold(
                                color: AppColors.textPrimary(context),
                                tabular: true,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text('XP').caption(
                              color: AppColors.textMuted(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Right Column: Concentric Streak Badge (r=12 inside r=24, pad=20) & Sessions
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary100.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              color: AppColors.accentText(context),
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'home_day_streak'.trParams({
                                'count': '${controller.streakDays}',
                              }),
                            ).captionBold(
                              color: AppColors.accentText(context),
                              tabular: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'home_sessions_logged'.trParams({
                          'count': '${controller.sessionsLogged}',
                        }),
                      ).caption(
                        color: AppColors.textMuted(context),
                        tabular: true,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // XP Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 8,
                  width: double.infinity,
                  color: AppColors.trackBg(context),
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0.0, end: xpFraction),
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 240),
                    curve: _progressCurve,
                    builder: (context, animatedValue, _) {
                      return FractionallySizedBox(
                        widthFactor: animatedValue.clamp(0.0, 1.0),
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: AppColors.primary100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}
