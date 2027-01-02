import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WorkoutCard extends StatelessWidget {
  const WorkoutCard({
    super.key,
    required this.routine,
    this.editKey,
    this.startKey,
    this.deleteKey,
  });

  final Routine routine;
  final Key? editKey;
  final Key? startKey;
  final Key? deleteKey;

  @override
  Widget build(BuildContext context) {
    final controller = WorkoutsController.to;
    final exercisesText = routine.exercises
        .map((e) => ExerciseCatalog.instance.resolveExerciseName(e))
        .join(' · ');

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.hairline(context), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top section — tap left/center to edit, isolated 48x48 Delete button on right
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: editKey,
                    onTap: () => controller.showEditSheet(context, routine),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Icon bubble
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated(context),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              routine.icon,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  routine.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ).subtitle1(
                                  color: AppColors.textPrimary(context),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  exercisesText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ).body2(color: AppColors.textMuted(context)),
                                const SizedBox(height: 6),
                                Text(
                                  'workouts_exercises_sets'.trParams({
                                    'exercises':
                                        '${routine.exercises.length}',
                                    'sets': '${routine.totalSets}',
                                  }),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ).captionBold(
                                  color: AppColors.accentText(context),
                                  tabular: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, right: 6),
                child: IconButton(
                  key: deleteKey,
                  onPressed: () => controller.confirmDelete(context, routine),
                  tooltip: 'workouts_delete'.tr,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textMuted(context),
                    size: 22,
                  ),
                ),
              ),
            ],
          ),
          // Divider
          Divider(
            color: AppColors.hairline(context),
            height: 1,
            thickness: 1,
          ),
          // Bottom section — start session
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: startKey,
              onTap: () => SessionController.to
                  .showStartConfirmation(context, routine),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(13, 12, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Transform.translate(
                        offset: const Offset(1.5, 0),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.accentText(context),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('workouts_start_session'.tr).body2Bold(
                        color: AppColors.accentText(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
