import 'package:albert/features/home/presentation/getx/home_controller.dart';
import 'package:albert/features/navigation_bar/presentation/widgets/getx/navigation_bar_controller.dart';
import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/tour/presentation/controllers/workouts_tour_controller.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/workouts/workouts.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:albert/features/profile/profile.dart';
import 'package:albert/features/home/home.dart';
import 'package:albert/features/login/login.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/profile/domain/repositories/profile_repository.dart';
import 'package:albert/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:albert/features/profile/data/datasources/profile_local_datasource.dart';
import 'package:albert/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:albert/core/network/network_info.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';
import 'package:albert/features/workouts/data/datasources/workout_local_datasource.dart';
import 'package:albert/features/workouts/data/datasources/workout_remote_datasource.dart';
import 'package:albert/features/workouts/data/models/workout_model.dart';
import 'package:albert/features/workouts/data/repositories/workout_repository_impl.dart';
import 'package:albert/features/workouts/domain/repositories/workout_repository.dart';
import 'package:albert/features/workouts/domain/usecases/add_workout.dart';
import 'package:albert/features/workouts/domain/usecases/delete_workout.dart';
import 'package:albert/features/workouts/domain/usecases/get_workouts.dart';
import 'package:albert/features/login/data/datasources/auth_remote_datasource.dart';
import 'package:albert/features/login/data/datasources/auth_remote_datasource_impl.dart';
import 'package:albert/features/login/data/repositories/auth_repository_impl.dart';
import 'package:albert/features/login/domain/repositories/auth_repository.dart';
import 'package:albert/features/login/domain/usecases/sign_in_with_google.dart';
import 'package:albert/features/login/domain/usecases/sign_out.dart';
import 'package:albert/features/home/data/datasources/home_local_datasource.dart';
import 'package:albert/features/home/data/datasources/home_local_datasource_impl.dart';
import 'package:albert/features/home/data/repositories/home_repository_impl.dart';
import 'package:albert/features/home/domain/repositories/home_repository.dart';
import 'package:albert/features/home/domain/usecases/get_home_summary.dart';
import 'package:albert/features/progress/data/datasources/progress_local_datasource.dart';
import 'package:albert/features/progress/data/datasources/progress_local_datasource_impl.dart';
import 'package:albert/features/progress/data/datasources/progress_remote_datasource.dart';
import 'package:albert/features/progress/data/datasources/progress_remote_datasource_impl.dart';
import 'package:albert/features/progress/data/repositories/progress_repository_impl.dart';
import 'package:albert/features/progress/domain/repositories/progress_repository.dart';
import 'package:albert/features/progress/domain/usecases/get_daily_progress.dart';
import 'package:albert/features/progress/domain/usecases/get_progress_stats.dart';
import 'package:get/get.dart';

void registerGetxControllers() {
  // Register Data sources & Repositories
  final profileLocalSource = ProfileLocalDataSourceImpl(boxAuth);
  final profileRemoteSource = ProfileRemoteDataSourceImpl();
  Get.put<ProfileRepository>(
    ProfileRepositoryImpl(
      localDataSource: profileLocalSource,
      remoteDataSource: profileRemoteSource,
    ),
    permanent: true,
  );

  // Register Workouts Clean Architecture dependencies & usecases
  final workoutCacheBox = Hive.box<WorkoutModel>('workoutCacheBox');
  final workoutLocalSource = WorkoutLocalDataSourceImpl(workoutCacheBox);
  final workoutRemoteSource = WorkoutRemoteDataSourceImpl();
  final networkInfo = NetworkInfoImpl(Connectivity());
  final workoutRepo = WorkoutRepositoryImpl(
    remote: workoutRemoteSource,
    local: workoutLocalSource,
    networkInfo: networkInfo,
  );
  Get.put<WorkoutRepository>(workoutRepo, permanent: true);

  Get.put(GetWorkouts(workoutRepo), permanent: true);
  Get.put(AddWorkout(workoutRepo), permanent: true);
  Get.put(DeleteWorkout(workoutRepo), permanent: true);

  // Register Login Clean Architecture dependencies & usecases
  final authRemoteSource = AuthRemoteDataSourceImpl();
  Get.put<AuthRemoteDataSource>(authRemoteSource, permanent: true);
  final authRepo = AuthRepositoryImpl(remoteDataSource: authRemoteSource);
  Get.put<AuthRepository>(authRepo, permanent: true);
  Get.put(SignInWithGoogle(authRepo), permanent: true);
  Get.put(SignOut(authRepo), permanent: true);

  // Register Home Clean Architecture dependencies & usecases
  final homeLocalSource = HomeLocalDataSourceImpl();
  Get.put<HomeLocalDataSource>(homeLocalSource, permanent: true);
  final homeRepo = HomeRepositoryImpl(localDataSource: homeLocalSource);
  Get.put<HomeRepository>(homeRepo, permanent: true);
  Get.put(GetHomeSummary(homeRepo), permanent: true);

  // Register Progress Clean Architecture dependencies & usecases
  final progressRemoteSource = ProgressRemoteDataSourceImpl();
  final progressLocalSource = ProgressLocalDataSourceImpl();
  Get.put<ProgressRemoteDataSource>(progressRemoteSource, permanent: true);
  Get.put<ProgressLocalDataSource>(progressLocalSource, permanent: true);
  final progressRepo = ProgressRepositoryImpl(
    remoteDataSource: progressRemoteSource,
    localDataSource: progressLocalSource,
  );
  Get.put<ProgressRepository>(progressRepo, permanent: true);
  Get.put(GetProgressStats(progressRepo), permanent: true);
  Get.put(GetDailyProgress(progressRepo), permanent: true);

  Get.put(NavigationBarController());
  Get.put(AppTourController(), permanent: true);
  Get.put(WorkoutsTourController(), permanent: true);
  Get.put(WorkoutsController());
  Get.put(SessionController());
  Get.put(LoginController());
  Get.put(ProfileController(), permanent: true);
  Get.put(ProgressController(), permanent: true);
  Get.put(HomeController(), permanent: true);
}
