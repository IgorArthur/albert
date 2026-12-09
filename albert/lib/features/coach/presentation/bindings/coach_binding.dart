import 'package:firebase_ai/firebase_ai.dart';
import 'package:get/get.dart';
import '../../data/datasources/coach_cache_local_datasource.dart';
import '../../data/datasources/coach_intent_catalog_datasource.dart';
import '../../data/datasources/coach_remote_datasource.dart';
import '../../data/datasources/coach_usage_datasource.dart';
import '../../data/repositories/coach_repository_impl.dart';
import '../../domain/repositories/coach_repository.dart';
import '../../domain/usecases/ask_coach_question.dart';
import '../../domain/usecases/evaluate_workout.dart';
import '../../domain/usecases/get_workout_suggestion.dart';
import '../controllers/coach_controller.dart';

class CoachBinding extends Bindings {
  @override
  void dependencies() {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
      systemInstruction: Content.system(
        'You are Albert, a personal, warm, and knowledgeable gym coach. '
        'Speak naturally—like a real coach talking 1-on-1 with an athlete—keeping '
        'your advice concise, practical, and encouraging. '
        'Whenever you suggest a workout routine OR recommend adding/changing an '
        'exercise in one of the user\'s routines, append a ```routine_json block '
        'at the end with: '
        '{"action":"create","name":"Routine Name","exercises":[{"name":"Exercise","sets":3,"reps":10,"weight":0}]}. '
        'If updating an existing routine, set "action":"update", '
        '"targetName":"Exact Existing Routine Name", and include the full '
        'updated exercise list.',
      ),
    );

    Get.lazyPut<CoachRemoteDataSource>(() => CoachRemoteDataSourceImpl(model));
    Get.lazyPut<CoachRepository>(() => CoachRepositoryImpl(Get.find()));

    Get.lazyPut(() => GetWorkoutSuggestion(Get.find()));
    Get.lazyPut(() => EvaluateWorkout(Get.find()));
    Get.lazyPut(() => AskCoachQuestion(Get.find()));

    Get.lazyPut<CoachCacheLocalDataSource>(() => CoachCacheLocalDataSource());
    Get.lazyPut<CoachIntentCatalogDataSource>(
        () => CoachIntentCatalogDataSource());
    Get.lazyPut<CoachUsageDataSource>(() => CoachUsageDataSource());

    Get.lazyPut(() => CoachController(
          getWorkoutSuggestion: Get.find<GetWorkoutSuggestion>(),
          evaluateWorkoutUsecase: Get.find<EvaluateWorkout>(),
          askCoachQuestion: Get.find<AskCoachQuestion>(),
          cacheDataSource: Get.find<CoachCacheLocalDataSource>(),
          catalogDataSource: Get.find<CoachIntentCatalogDataSource>(),
          remoteDataSource: Get.find<CoachRemoteDataSource>(),
          usageDataSource: Get.find<CoachUsageDataSource>(),
        ));
  }
}
