import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../workouts/domain/entities/workout.dart';
import '../../data/datasources/coach_cache_local_datasource.dart';
import '../../data/datasources/coach_intent_catalog_datasource.dart';
import '../../data/datasources/coach_remote_datasource.dart';
import '../../data/datasources/coach_usage_datasource.dart';
import '../../domain/entities/coach_message.dart';
import '../../domain/services/intent_matcher.dart';
import '../../domain/usecases/answer_faq.dart';
import '../../domain/usecases/ask_coach_question.dart';
import '../../domain/usecases/evaluate_workout.dart';
import '../../domain/usecases/get_workout_suggestion.dart';

class CoachController extends GetxController {
  final GetWorkoutSuggestion getWorkoutSuggestion;
  final EvaluateWorkout evaluateWorkoutUsecase;
  final AskCoachQuestion askCoachQuestion;
  final CoachCacheLocalDataSource? cacheDataSource;
  final CoachIntentCatalogDataSource? catalogDataSource;
  final CoachRemoteDataSource? remoteDataSource;
  final CoachUsageDataSource? usageDataSource;

  FaqCoachGateway? _faqGateway;

  CoachController({
    required this.getWorkoutSuggestion,
    required this.evaluateWorkoutUsecase,
    required this.askCoachQuestion,
    this.cacheDataSource,
    this.catalogDataSource,
    this.remoteDataSource,
    this.usageDataSource,
  });

  static const _historyBoxName = 'coachChatBox';
  static const _historyKey = 'history';
  static const _maxHistoryWindow = 8;

  final messages = <CoachMessage>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    _loadHistory();
    _initFaqGateway();
  }

  Future<void> _initFaqGateway() async {
    if (cacheDataSource == null ||
        catalogDataSource == null ||
        remoteDataSource == null) {
      return;
    }
    try {
      final catalog = await catalogDataSource!.loadFromAsset();
      await cacheDataSource!.initAndPurgeVersion(catalog.version);
      _faqGateway = FaqCoachGateway(
        catalog: catalog,
        matcher: IntentMatcher(catalog),
        cache: cacheDataSource!,
        remote: remoteDataSource!,
        currentLang: () => Get.locale?.languageCode == 'en' ? 'en' : 'pt',
        usage: usageDataSource,
      );
    } catch (e) {
      debugPrint('CoachController initFaqGateway error: $e');
    }
  }

  Future<Box> _getBox() async => Hive.isBoxOpen(_historyBoxName)
      ? Hive.box(_historyBoxName)
      : await Hive.openBox(_historyBoxName);

  DocumentReference<Map<String, dynamic>>? get _historyDoc {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('coach')
        .doc('history');
  }

  List<CoachMessage> _parseMessages(List raw) {
    return raw.whereType<Map>().map((item) {
      final senderName = item['sender'] as String? ?? 'user';
      final sender = senderName == MessageSender.coach.name
          ? MessageSender.coach
          : MessageSender.user;
      final ts = DateTime.tryParse(item['timestamp'] as String? ?? '') ??
          DateTime.now();
      return CoachMessage(
        text: item['text'] as String? ?? '',
        sender: sender,
        timestamp: ts,
        isError: item['isError'] as bool? ?? false,
      );
    }).toList();
  }

  Future<void> _loadHistory() async {
    try {
      final box = await _getBox();
      final raw = box.get(_historyKey);
      if (raw is List) {
        messages.assignAll(_parseMessages(raw));
      }

      final doc = _historyDoc;
      if (doc != null) {
        final snapshot = await doc.get();
        final remoteRaw = snapshot.data()?['messages'];
        if (remoteRaw is List) {
          messages.assignAll(_parseMessages(remoteRaw));
          await box.put(_historyKey, remoteRaw);
        }
      }
    } catch (e) {
      debugPrint('CoachController loadHistory error: $e');
    }
  }

  Future<void> _saveHistory() async {
    try {
      final data = messages
          .map((m) => {
                'text': m.text,
                'sender': m.sender.name,
                'timestamp': m.timestamp.toIso8601String(),
                'isError': m.isError,
              })
          .toList();
      final box = await _getBox();
      await box.put(_historyKey, data);

      final doc = _historyDoc;
      if (doc != null) {
        await doc.set({
          'messages': data,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('CoachController saveHistory error: $e');
    }
  }

  String _buildUserContext() {
    final parts = <String>[];

    if (Get.isRegistered<ProfileController>()) {
      final p = ProfileController.to;
      final ageStr = p.age != null ? ', ${p.age}y' : '';
      parts.add(
        'Athlete: ${p.displayName.value}$ageStr, '
        '${p.heightCm.value.round()}cm, ${p.weightKg.value.toStringAsFixed(1)}kg',
      );
    }

    if (Get.isRegistered<ProgressController>()) {
      final pr = ProgressController.to;
      parts.add(
        'Stats: Lv${pr.level.value}, ${pr.streakDays.value}d streak, '
        '${pr.totalSessions.value} sessions, ${pr.formattedTotalVolume}',
      );
    }

    if (Get.isRegistered<WorkoutsController>()) {
      final routines = WorkoutsController.to.routines;
      if (routines.isNotEmpty) {
        final summary = routines
            .take(5)
            .map((r) => '${r.name}(${r.exercises.length})')
            .join(', ');
        parts.add('Routines: $summary');
      }
    }

    final sessions = boxWorkoutSessions.values
        .whereType<WorkoutSession>()
        .where((s) => s.finishedAt != null)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    if (sessions.isNotEmpty) {
      final recent = sessions.take(3).map((s) {
        final date = s.startedAt.toIso8601String().split('T').first;
        return '${s.routineName}($date)';
      }).join(', ');
      parts.add('Recent: $recent');
    }

    return parts.join(' | ');
  }

  Future<({bool allowed, int remaining, Duration? resetsIn})>
      getUsageQuota() async {
    if (usageDataSource == null) {
      return (allowed: true, remaining: 3, resetsIn: null);
    }
    return usageDataSource!.checkQuota();
  }

  Future<void> clearHistory() async {
    messages.clear();
    await _saveHistory();
  }

  Future<void> sendQuestion(String question) async {
    if (question.trim().isEmpty) return;

    isLoading.value = true;
    errorMessage.value = null;

    final userMsg = CoachMessage(
      text: question,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
    );
    messages.add(userMsg);
    _saveHistory();

    if (_faqGateway != null) {
      final faqResult = await _faqGateway!.tryAnswer(question);
      final handled = faqResult.fold(
        (failure) {
          debugPrint('CoachController FAQ error: ${failure.message}');
          if (failure.message.startsWith('Coach Albert limit usage reached')) {
            messages.add(CoachMessage(
              text: failure.message,
              sender: MessageSender.coach,
              timestamp: DateTime.now(),
              isError: true,
            ));
            _saveHistory();
          } else {
            errorMessage.value = failure.message;
          }
          return true;
        },
        (reply) {
          if (reply == null) return false;
          messages.add(CoachMessage(
            text: reply.text,
            sender: MessageSender.coach,
            timestamp: DateTime.now(),
          ));
          _saveHistory();
          return true;
        },
      );
      if (handled) {
        isLoading.value = false;
        return;
      }
    }

    if (usageDataSource != null) {
      final quota = await usageDataSource!.checkQuota();
      if (!quota.allowed) {
        final hours = (quota.resetsIn?.inHours ?? 0) + 1;
        messages.add(CoachMessage(
          text: 'Coach Albert limit usage reached. Resets in $hours hour(s).',
          sender: MessageSender.coach,
          timestamp: DateTime.now(),
          isError: true,
        ));
        _saveHistory();
        isLoading.value = false;
        return;
      }
    }

    final totalPrior = messages.length - 1;
    final windowStart =
        totalPrior > _maxHistoryWindow ? totalPrior - _maxHistoryWindow : 0;
    final priorHistory = messages.sublist(windowStart, totalPrior);
    final contextSummary = _buildUserContext();
    final prompt = contextSummary.isNotEmpty
        ? '[Context: $contextSummary]\n\n$question'
        : question;
    final result = await askCoachQuestion(
      AskCoachQuestionParams(question: prompt, history: priorHistory),
    );
    result.fold(
      (failure) {
        debugPrint('CoachController error: ${failure.message}');
        errorMessage.value = failure.message;
      },
      (answer) {
        messages.add(answer);
        _saveHistory();
        usageDataSource?.recordQuestion();
      },
    );

    isLoading.value = false;
  }

  Future<void> suggestNextWorkout({
    required String goal,
    required List<Workout> recentWorkouts,
  }) async {
    isLoading.value = true;
    final result = await getWorkoutSuggestion(GetWorkoutSuggestionParams(goal: goal, recentWorkouts: recentWorkouts));
    result.fold(
      (failure) => errorMessage.value = failure.message,
      (suggestion) => messages.add(CoachMessage(
        text: '🔥 Suggested Suggestion:\n${suggestion.exerciseName}: ${suggestion.sets}x${suggestion.reps}\n\nReasoning: ${suggestion.reasoning}',
        sender: MessageSender.coach,
        timestamp: DateTime.now(),
      )),
    );
    isLoading.value = false;
  }
}
