import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Displays the bundled anatomical illustration for [exercise] in a modal
/// bottom sheet, falling back gracefully to a coming-soon or custom-exercise
/// notice when no local asset exists.
void showExerciseMediaSheet(BuildContext context, Exercise exercise) {
  final isDark = AppColors.isDark(context);
  final isCustom = exercise.isCustom;
  final catalogId = exercise.catalogId;
  final entry = ExerciseCatalog.instance.byId(catalogId);
  final resolvedName =
      ExerciseCatalog.instance.resolveExerciseName(exercise).trim();
  final displayTitle =
      resolvedName.isNotEmpty ? resolvedName : 'workout_exercise_label'.tr;
  final muscleGroupKey = exercise.muscleGroup ?? entry?.muscleGroup;
  final equipmentKey = normalizeEquipmentKey(
    exercise.equipment ?? entry?.equipment,
  );

  Widget buildNoticeCard(BuildContext sheetCtx, String title, String body) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.surfaceElevated(sheetCtx)
            : AppColors.inputFill(sheetCtx),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCustom
                ? Icons.info_outline_rounded
                : Icons.play_circle_outline_rounded,
            color: AppColors.primary100,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ).subtitle2(
                  color: AppColors.textPrimary(sheetCtx),
                ),
                const SizedBox(height: 4),
                Text(body).body2(
                  color: AppColors.textMuted(sheetCtx),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Theme.of(context).cardColor,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.hairline(sheetCtx),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (!isCustom && catalogId != null && catalogId.isNotEmpty) ...[
              Text(
                displayTitle,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ).subtitle1(color: AppColors.textPrimary(sheetCtx)),
              if (muscleGroupKey != null || equipmentKey.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (muscleGroupKey != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary100.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('muscle_group_$muscleGroupKey'.tr)
                            .captionBold(
                          color: AppColors.accentText(sheetCtx),
                        ),
                      ),
                    if (equipmentKey.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated(sheetCtx),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('equipment_$equipmentKey'.tr).captionBold(
                          color: AppColors.textMuted(sheetCtx),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.asset(
                    'assets/images/exercises/$catalogId.jpg',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => buildNoticeCard(
                      sheetCtx,
                      'workout_media_coming_soon_title'.tr,
                      'workout_media_coming_soon_body'.trParams({
                        'name': displayTitle,
                      }),
                    ),
                  ),
                ),
              ),
            ] else
              buildNoticeCard(
                sheetCtx,
                isCustom
                    ? 'workout_custom_exercise_title'.tr
                    : 'workout_media_coming_soon_title'.tr,
                isCustom
                    ? 'workout_custom_exercise_notice'.tr
                    : 'workout_media_coming_soon_body'.trParams({
                        'name': displayTitle,
                      }),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.of(sheetCtx).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary100,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: Text(
                'tour_btn_done'.tr,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ).body2Bold(color: Colors.white),
            ),
          ],
        ),
      ),
    ),
  );
}
