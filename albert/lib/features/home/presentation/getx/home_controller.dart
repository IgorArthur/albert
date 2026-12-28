import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/utils/go_router/files/routes.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';

class HomeController extends GetxController {
  static HomeController get to => Get.find();

  // ─── Getters ──────────────────────────────────────────────────────────────

  int get level => ProgressController.to.level.value;
  int get currentXp => ProgressController.to.currentXp.value;
  int get maxXp => ProgressController.to.xpToNextLevel.value + currentXp;
  int get streakDays => ProgressController.to.streakDays.value;
  int get sessionsLogged => ProgressController.to.totalSessions.value;

  bool get hasRoutines => WorkoutsController.to.routines.isNotEmpty;

  String get nextWorkoutName =>
      WorkoutsController.to.routines.isNotEmpty
          ? WorkoutsController.to.routines.first.name
          : 'home_no_routine'.tr;

  RxList<Routine> get routines => WorkoutsController.to.routines;

  // ─── Actions ──────────────────────────────────────────────────────────────

  void startNextWorkout(BuildContext context) {
    final routines = WorkoutsController.to.routines;
    if (routines.isEmpty) {
      context.go(Routes.workoutsPage);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navContext = rootNavigatorKey.currentContext;
        if (navContext != null && navContext.mounted) {
          WorkoutsController.to.showAddSheet(navContext);
        }
      });
      return;
    }
    SessionController.to.showStartConfirmation(context, routines.first);
  }

  void openCoach([BuildContext? context]) {
    if (context != null) {
      context.go(Routes.coachPage);
      return;
    }
    rootNavigatorKey.currentContext?.go(Routes.coachPage);
  }

  void onRoutineTap(BuildContext context, Routine routine) {
    WorkoutsController.to.setPendingEditRoutine(routine);
    context.go(Routes.workoutsPage);
  }

  void seeAllRoutines(BuildContext context) {
    context.go(Routes.workoutsPage);
  }
}
