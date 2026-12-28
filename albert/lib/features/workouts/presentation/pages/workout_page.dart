import 'package:albert/features/utils/utils.dart';
import 'package:albert/features/utils/widgets/tactile_press.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../utils/colors/app_colors.dart';
import '../../../utils/fonts/app_fonts.dart';
import '../controllers/workout_controller.dart';
import '../widgets/workout_tile.dart';

class WorkoutPage extends StatelessWidget {
  const WorkoutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<WorkoutController>();
    final topPadding = MediaQuery.of(context).viewPadding.top;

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
              Text('workouts_library'.tr.toUpperCase())
                  .overline(color: AppColors.accentText(context)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text('workouts_title'.tr)
                        .display(color: AppColors.textPrimary(context)),
                  ),
                  TactilePress(
                    onTap: () => refreshAppData(),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated(context),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.hairline(context),
                        ),
                      ),
                      child: Icon(
                        Icons.refresh_rounded,
                        color: AppColors.textPrimary(context),
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('workouts_logged_history'.tr)
                  .body1(color: AppColors.textMuted(context)),
              const SizedBox(height: 32),
              // Workouts List
              Obx(() {
                if (controller.isLoading.value) {
                  return SizedBox(
                    height: MediaQuery.of(context).size.height * 0.45,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary100,
                      ),
                    ),
                  );
                }

                if (controller.errorMessage.value != null) {
                  return SizedBox(
                    height: MediaQuery.of(context).size.height * 0.45,
                    child: Center(
                      child: Text(controller.errorMessage.value!)
                          .subtitle2(color: AppColors.error100),
                    ),
                  );
                }

                final list = controller.workouts;
                if (list.isEmpty) {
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
                          Text('workouts_no_logged'.tr)
                              .subtitle2(color: AppColors.textMuted(context)),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 24.0),
                  itemCount: list.length,
                  itemBuilder: (context, index) =>
                      WorkoutTile(workout: list[index]),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
