import 'package:albert/features/home/presentation/getx/home_controller.dart';
import 'package:albert/features/home/presentation/widgets/coach_albert_card.dart';
import 'package:albert/features/home/presentation/widgets/level_card.dart';
import 'package:albert/features/home/presentation/widgets/routine_card.dart';
import 'package:albert/features/home/presentation/widgets/start_workout_card.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/utils.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = HomeController.to;
    final topPadding = MediaQuery.of(context).padding.top;
    final routineStripHeight =
        160.0 * TextSizeManager.currentSize.scale.clamp(1.0, 1.3);

    final tour =
        Get.isRegistered<AppTourController>() ? AppTourController.to : null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      SessionController.to.promptRestoreIfNeeded(context);
      if (tour != null &&
          SessionController.to.activeSession.value == null &&
          ModalRoute.of(context)?.isCurrent == true) {
        tour.startIfPending(context);
      }
    });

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
              // Welcome Header — quiet eyebrow so the single hero CTA dominates
              Text('home_welcome_back'.tr)
                  .overline(color: AppColors.textMuted(context)),
              const SizedBox(height: 6),
              Builder(builder: (context) {
                final profile = Get.isRegistered<ProfileController>()
                    ? ProfileController.to
                    : null;
                if (profile == null) {
                  return Text('home_subtitle'.tr)
                      .display(color: AppColors.textPrimary(context));
                }
                return Obx(() {
                  final rawName = profile.displayName.value.trim();
                  final greeting = profile.hasValidName
                      ? 'home_subtitle_named'.trParams({
                          'name': rawName.split(RegExp(r'\s+')).first,
                        })
                      : 'home_subtitle'.tr;
                  return Text(greeting)
                      .display(color: AppColors.textPrimary(context));
                });
              }),
              const SizedBox(height: 6),
              Text('home_body'.tr).body1(color: AppColors.textMuted(context)),

              const SizedBox(height: 24),
              // Primary Hero Action (Pareto + Von Restorff: single accent surface)
              StartWorkoutCard(key: tour?.startWorkoutKey),
              const SizedBox(height: 12),
              // Secondary Quiet Surface Action
              const CoachAlbertCard(),

              const SizedBox(height: 24),
              // Athlete Level Card
              const LevelCard(),

              const SizedBox(height: 28),
              // Routines Section — reactive, hidden when empty
              Obx(() {
                final routines = controller.routines;

                if (routines.isEmpty) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text('home_your_routines'.tr).subtitle1(
                            color: AppColors.textPrimary(context),
                          ),
                        ),
                        TextButton(
                          onPressed: () => controller.seeAllRoutines(context),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            foregroundColor: AppColors.accentText(context),
                          ),
                          child: Text('home_see_all'.tr).body2Bold(
                            color: AppColors.accentText(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: routineStripHeight,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: routines.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (_, index) =>
                            RoutineCard(routine: routines[index]),
                      ),
                    ),
                    const SizedBox(height: 16),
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
