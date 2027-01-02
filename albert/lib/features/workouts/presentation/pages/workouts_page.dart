import 'package:albert/features/tour/presentation/controllers/workouts_tour_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/utils.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/widgets/dashed_border_painter.dart';
import 'package:albert/features/workouts/presentation/widgets/workout_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class WorkoutsPage extends StatelessWidget {
  const WorkoutsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = WorkoutsController.to;
    final workoutsTour = Get.isRegistered<WorkoutsTourController>()
        ? WorkoutsTourController.to
        : null;
    final hasPendingEditRoutine = controller.hasPendingEditRoutine;
    controller.handlePendingEditSheet(context);
    if (workoutsTour != null && !hasPendingEditRoutine) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        if (ModalRoute.of(context)?.isCurrent != true) return;
        workoutsTour.startIfEligible(
          context,
          isEmpty: controller.routines.isEmpty,
        );
      });
    }
    final topPadding = MediaQuery.of(context).padding.top;
    final isDark = AppColors.isDark(context);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: refreshAppData,
        color: AppColors.primary100,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(20.0, topPadding + 24.0, 20.0, 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              KeyedSubtree(
                key: workoutsTour?.headerKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('workouts_library'.tr)
                        .overline(color: AppColors.accentText(context)),
                    const SizedBox(height: 6),
                    Text('workouts_title'.tr)
                        .display(color: AppColors.textPrimary(context)),
                    const SizedBox(height: 6),
                    Text('workouts_subtitle'.tr)
                        .body1(color: AppColors.textMuted(context)),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              // Routines list
              Obx(() {
                final routines = controller.routines;
                if (routines.isEmpty) {
                  return SizedBox(
                    height: MediaQuery.of(context).size.height * 0.45,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.fitness_center_rounded,
                            color: AppColors.textMuted(context),
                            size: 48,
                          ),
                          const SizedBox(height: 16),
                          Text('workouts_empty'.tr)
                              .subtitle2(color: AppColors.textMuted(context)),
                          const SizedBox(height: 14),
                          ElevatedButton.icon(
                            key: workoutsTour?.emptyAddRoutineKey,
                            onPressed: () => controller.showAddSheet(context),
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: Text('workouts_build_new'.tr)
                                .body2Bold(color: Colors.white),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary100,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              minimumSize: const Size(48, 48),
                              padding:
                                  const EdgeInsets.fromLTRB(17, 12, 20, 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: routines.length,
                      itemBuilder: (context, index) => WorkoutCard(
                        routine: routines[index],
                        editKey: index == 0
                            ? workoutsTour?.firstRoutineEditKey
                            : null,
                        startKey: index == 0
                            ? workoutsTour?.firstRoutineStartKey
                            : null,
                        deleteKey: index == 0
                            ? workoutsTour?.firstRoutineDeleteKey
                            : null,
                      ),
                    ),
                    // ── Dashed Add Routine button at end of list ─────────────
                    CustomPaint(
                      key: workoutsTour?.addRoutineKey,
                      painter: DashedBorderPainter(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.24)
                            : Colors.black.withValues(alpha: 0.24),
                        radius: 16,
                        strokeWidth: 1.2,
                        dashLength: 5,
                        gapLength: 4,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () => controller.showAddSheet(context),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                CustomPaint(
                                  painter: DashedBorderPainter(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.28)
                                        : Colors.black.withValues(alpha: 0.28),
                                    radius: 10,
                                    strokeWidth: 1.2,
                                    dashLength: 4,
                                    gapLength: 3,
                                  ),
                                  child: SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Icon(
                                      Icons.add_rounded,
                                      size: 20,
                                      color: AppColors.textMuted(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    'workouts_build_new'.tr,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ).subtitle2(
                                    color: AppColors.textPrimary(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
