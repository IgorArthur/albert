import 'package:albert/features/home/presentation/getx/home_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class RoutineCard extends StatelessWidget {
  const RoutineCard({super.key, required this.routine});

  final Routine routine;

  @override
  Widget build(BuildContext context) {
    final cardWidth = 148.0 * TextSizeManager.currentSize.scale.clamp(1.0, 1.25);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => HomeController.to.onRoutineTap(context, routine),
      child: Container(
        width: cardWidth,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.hairline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              routine.icon,
              style: const TextStyle(fontSize: 28),
            ),
            const Spacer(),
            Text(
              routine.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ).body1Bold(color: AppColors.textPrimary(context)),
            const SizedBox(height: 4),
            Text(
              'home_exercises'.trParams({
                'count': '${routine.exercises.length}',
              }),
            ).caption(
              color: AppColors.textMuted(context),
              tabular: true,
            ),
          ],
        ),
      ),
    );
  }
}
