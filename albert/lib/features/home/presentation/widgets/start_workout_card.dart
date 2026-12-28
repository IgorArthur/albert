import 'package:albert/features/home/presentation/getx/home_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/widgets/tactile_press.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class StartWorkoutCard extends StatelessWidget {
  const StartWorkoutCard({super.key});

  static const Color _heroInk = Color(0xFF1F0A04);

  @override
  Widget build(BuildContext context) {
    final controller = HomeController.to;

    return Obx(() {
      final hasRoutines = controller.routines.isNotEmpty;
      final firstRoutine = hasRoutines ? controller.routines.first : null;

      return TactilePress(
        scale: 0.985,
        onTap: () => controller.startNextWorkout(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: double.infinity,
            minHeight: 136,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryGradientStart, AppColors.primary100],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        hasRoutines
                            ? 'home_start_now'.tr.toUpperCase()
                            : 'nav_workouts'.tr.toUpperCase(),
                      ).overline(
                        color: _heroInk.withValues(alpha: 0.80),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        hasRoutines
                            ? firstRoutine!.name
                            : 'workouts_build_first'.tr,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ).headline(color: _heroInk),
                      const SizedBox(height: 6),
                      Text(
                        hasRoutines
                            ? 'home_exercises'.trParams({
                                'count': '${firstRoutine!.exercises.length}',
                              })
                            : 'workouts_empty_home_sub'.tr,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ).body2(
                        color: _heroInk.withValues(alpha: 0.86),
                        tabular: hasRoutines,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Concentric inner badge: outer r=24, pad=20 -> inner r=14 (max(4, 12))
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _heroInk.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: hasRoutines
                      ? Transform.translate(
                          offset: const Offset(1.5, 0),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: _heroInk,
                            size: 28,
                          ),
                        )
                      : const Icon(
                          Icons.add_rounded,
                          color: _heroInk,
                          size: 26,
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
