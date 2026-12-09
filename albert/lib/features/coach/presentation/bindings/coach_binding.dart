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
        'You are a certified gym coach. Give concise, safe, evidence-based '
        'workout suggestions and evaluations. Always respond in the exact '
        'format requested by the prompt. Whenever you suggest a workout '
        'routine in chat, append a ```routine_json block at the end with: '
        '{"name":"Routine Name","exercises":[{"name":"Exercise","sets":3,"reps":10,"weight":0}]}.',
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
