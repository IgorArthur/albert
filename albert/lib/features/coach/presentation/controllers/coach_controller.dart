import 'dart:convert';

import 'package:albert/features/onboarding/data/datasources/onboarding_local_datasource.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/utils/go_router/files/routes.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../workouts/domain/entities/workout.dart';
import '../../data/datasources/coach_cache_local_datasource.dart';
import '../../data/datasources/coach_intent_catalog_datasource.dart';
import '../../data/datasources/coach_kb_datasource.dart';
import '../../data/datasources/coach_remote_datasource.dart';
import '../../data/datasources/coach_usage_datasource.dart';
import '../../domain/entities/coach_message.dart';
import '../../domain/services/intent_matcher.dart';
import '../../domain/services/knowledge_retriever.dart';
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
  final CoachKbDataSource? kbDataSource;
  final CoachRemoteDataSource? remoteDataSource;
  final CoachUsageDataSource? usageDataSource;

  FaqCoachGateway? _faqGateway;
  KnowledgeRetriever? _kbRetriever;
  OnboardingProfile? _onboardingProfile;

  CoachController({
    required this.getWorkoutSuggestion,
    required this.evaluateWorkoutUsecase,
    required this.askCoachQuestion,
    this.cacheDataSource,
    this.catalogDataSource,
    this.kbDataSource,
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
    _initKnowledgeAndFaq();
    _loadOnboarding();
  }

  Future<void> _loadOnboarding() async {
    try {
      _onboardingProfile =
          await OnboardingLocalDataSourceImpl().getCachedProfile();
    } catch (_) {}
  }

  Future<void> reloadForAuthChange() async {
    messages.clear();
    await _loadHistory();
    await _loadOnboarding();
  }

  Future<void> _initKnowledgeAndFaq() async {
    if (kbDataSource != null) {
      try {
        final kb = await kbDataSource!.load();
        _kbRetriever = KnowledgeRetriever(kb);
      } catch (e) {
        debugPrint('CoachController initKnowledgeBase error: $e');
      }
    }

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
        retriever: _kbRetriever,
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
        suggestedRoutine: item['suggestedRoutine'] is Map
            ? Map<String, dynamic>.from(item['suggestedRoutine'] as Map)
            : null,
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
                if (m.suggestedRoutine != null)
                  'suggestedRoutine': m.suggestedRoutine,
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

    if (_onboardingProfile != null) {
      final ob = _onboardingProfile!;
      final sportStr = ob.sport != null ? ' (${ob.sport})' : '';
      final limStr = ob.limitations.isNotEmpty
          ? ', Limits: ${ob.limitations.join("/")}'
          : '';
      parts.add(
        'Goal: ${ob.goal}$sportStr, ${ob.experienceLevel}, '
        '${ob.daysPerWeek}d/wk ${ob.sessionMinutes}m @ ${ob.place}$limStr',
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

  Future<({bool allowed, int remaining, Duration? resetsIn, bool isUnlimited})>
      getUsageQuota() async {
    if (usageDataSource == null) {
      return (
        allowed: true,
        remaining: 3,
        resetsIn: null,
        isUnlimited: false,
      );
    }
    return usageDataSource!.checkQuota();
  }

  Future<CoachAiMetrics?> getAiMetrics() async {
    return cacheDataSource?.getMetrics();
  }

  Future<void> clearHistory() async {
    messages.clear();
    await _saveHistory();
  }

  bool get _isUserSignedIn {
    try {
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return true;
    }
  }

  Future<void> sendQuestion(String question) async {
    if (!_isUserSignedIn) return;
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
    final kbBlock = _retrieveKnowledgeBlock(question);
    final promptHeaders = <String>[
      if (contextSummary.isNotEmpty) '[Context: $contextSummary]',
      if (kbBlock.isNotEmpty) kbBlock,
    ];
    final prompt = promptHeaders.isNotEmpty
        ? '${promptHeaders.join('\n')}\n\n$question'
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
        final parsed = _extractSuggestedRoutine(answer.text);
        messages.add(CoachMessage(
          text: parsed.cleanText,
          sender: answer.sender,
          timestamp: answer.timestamp,
          suggestedRoutine: parsed.routine,
        ));
        _saveHistory();
        usageDataSource?.recordQuestion();
      },
    );

    isLoading.value = false;
  }

  String _retrieveKnowledgeBlock(String question) {
    final retriever = _kbRetriever;
    if (retriever == null) return '';
    final ob = _onboardingProfile;
    final ctx = ob == null
        ? null
        : RetrievalContext(
            sport: ob.sport,
            place: ob.place,
            limitations: ob.limitations,
          );
    final cards = retriever.retrieve(question, context: ctx, topK: 3);
    return retriever.formatPromptBlock(cards);
  }

  ({String cleanText, Map<String, dynamic>? routine}) _extractSuggestedRoutine(
      String raw) {
    final regex = RegExp(r'```routine_json\s*([\s\S]*?)\s*```');
    final match = regex.firstMatch(raw);
    if (match == null) return (cleanText: raw, routine: null);
    try {
      final decoded = jsonDecode(match.group(1)!) as Map<String, dynamic>;
      final exercises = decoded['exercises'];
      final hasExercises = exercises is List &&
          exercises.any((e) =>
              e is Map && (e['name'] as String? ?? '').trim().isNotEmpty);
      final cleanText = raw.replaceAll(regex, '').trim();
      return (cleanText: cleanText, routine: hasExercises ? decoded : null);
    } catch (_) {
      return (cleanText: raw, routine: null);
    }
  }

  Future<void> applySuggestedRoutine(
    BuildContext context,
    Map<String, dynamic> routineData,
  ) async {
    final action = (routineData['action'] as String? ?? 'create').toLowerCase();
    final targetName = (routineData['targetName'] as String? ?? '').trim();
    final name = (routineData['name'] as String? ?? 'Coach Routine').trim();
    final rawExercises = routineData['exercises'] as List? ?? const [];
    final exercises = rawExercises.whereType<Map>().map((e) {
      return Exercise(
        name: (e['name'] as String? ?? 'Exercise').trim(),
        sets: (e['sets'] as num?)?.toInt() ?? 3,
        reps: (e['reps'] as num?)?.toInt() ?? 10,
        kg: (e['weight'] as num?)?.toDouble() ?? 0.0,
      );
    }).toList();

    final validExercises = exercises.isEmpty
        ? [Exercise(name: 'Exercise 1', sets: 3, reps: 10, kg: 0)]
        : exercises;

    Routine? existing;
    if (action == 'update') {
      final lookup = (targetName.isNotEmpty ? targetName : name).toLowerCase();
      for (final r in boxRoutines.values.whereType<Routine>()) {
        if (r.name.trim().toLowerCase() == lookup) {
          existing = r;
          break;
        }
      }
    }

    final Routine routine;
    if (existing != null) {
      existing.name = name.isEmpty ? existing.name : name;
      existing.exercises = validExercises;
      await boxRoutines.put(existing.id, existing);
      routine = existing;
    } else {
      routine = Routine(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name.isEmpty ? 'Coach Routine' : name,
        exercises: validExercises,
        icon: '🏋️',
        createdAt: DateTime.now(),
      );
      await boxRoutines.put(routine.id, routine);
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('routines')
            .doc(routine.id)
            .set(routineToMap(routine));
      } catch (e) {
        debugPrint('Error syncing coach suggested routine to Firestore: $e');
      }
    }

    if (Get.isRegistered<WorkoutsController>()) {
      WorkoutsController.to.refreshRoutines();
      WorkoutsController.to.setPendingEditRoutine(routine);
    }
    if (context.mounted) {
      context.go(Routes.workoutsPage);
    }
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
