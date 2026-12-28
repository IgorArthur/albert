import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../../domain/entities/workout.dart';

class WorkoutTile extends StatelessWidget {
  final Workout workout;
  const WorkoutTile({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    final unit = Get.isRegistered<ProfileController>()
        ? ProfileController.to.weightUnitDisplay.toLowerCase()
        : 'kg';
    final weightStr = workout.weightKg % 1 == 0
        ? workout.weightKg.toInt().toString()
        : workout.weightKg.toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline(context), width: 1),
      ),
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          // Icon bubble or Photo
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated(context),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: workout.photoUrl != null && workout.photoUrl!.isNotEmpty
                ? ClipOval(
                    child: Image.network(
                      workout.photoUrl!,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.fitness_center_rounded,
                        color: AppColors.accentText(context),
                        size: 22,
                      ),
                    ),
                  )
                : Icon(
                    Icons.fitness_center_rounded,
                    color: AppColors.accentText(context),
                    size: 22,
                  ),
          ),
          const SizedBox(width: 16),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workout.exerciseName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ).subtitle1(color: AppColors.textPrimary(context)),
                const SizedBox(height: 4),
                Text(
                  'workouts_tile_summary'.trParams({
                    'sets': '${workout.sets}',
                    'reps': '${workout.reps}',
                    'weight': weightStr,
                    'unit': unit,
                  }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ).body2(color: AppColors.textMuted(context), tabular: true),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Date
          Text(
            '${workout.date.day.toString().padLeft(2, '0')}/${workout.date.month.toString().padLeft(2, '0')}',
          ).captionBold(color: AppColors.textMuted(context), tabular: true),
        ],
      ),
    );
  }
}
