import 'dart:convert';

import 'package:albert/features/onboarding/data/datasources/onboarding_local_datasource.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/utils/go_router/files/routes.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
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
import '../../domain/services/coach_safety_guard.dart';
import '../../domain/services/coach_suggest_service.dart';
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

  String? _lastFailedQuestion;
  CoachSuggestOption? _lastFailedOption;

  bool get canRetryLastAction =>
      !isLoading.value &&
      (_lastFailedQuestion != null || _lastFailedOption != null);

  String? get displayErrorMessage {
    final raw = errorMessage.value;
    if (raw == null || raw.trim().isEmpty) return null;
    if (_isLimitReachedMessage(raw)) return raw;
    final lower = raw.toLowerCase();
    final isOffline = lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network') ||
        lower.contains('offline') ||
        lower.contains('connection') ||
        lower.contains('unavailable') ||
        lower.contains('timed out') ||
        lower.contains('timeout');
    return isOffline ? 'coach_error_offline'.tr : 'coach_error_generic'.tr;
  }

  Future<void> retryLastAction() async {
    if (isLoading.value) return;
    final failedQuestion = _lastFailedQuestion;
    final failedOption = _lastFailedOption;
    if (failedQuestion == null && failedOption == null) return;

    if (messages.isNotEmpty && messages.last.sender == MessageSender.user) {
      messages.removeLast();
    }

    _lastFailedQuestion = null;
    _lastFailedOption = null;
    errorMessage.value = null;

    if (failedOption != null) {
      await runSuggestOption(failedOption);
    } else if (failedQuestion != null) {
      await sendQuestion(failedQuestion);
    }
  }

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
        currentLang: () => currentAppLanguage,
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
      final rawText = item['text'] as String? ?? '';
      Map<String, dynamic>? savedRoutine = item['suggestedRoutine'] is Map
          ? Map<String, dynamic>.from(item['suggestedRoutine'] as Map)
          : null;
      var displayText = rawText;
      if (sender == MessageSender.coach &&
          (rawText.contains('```') || rawText.contains('"action"'))) {
        final extracted = extractSuggestedRoutine(rawText);
        displayText = extracted.cleanText;
        savedRoutine ??= extracted.routine;
      }
      return CoachMessage(
        text: displayText,
        sender: sender,
        timestamp: ts,
        isError: item['isError'] as bool? ?? false,
        suggestedRoutine: savedRoutine,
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

  String get currentAppLanguage {
    if (Get.isRegistered<ProfileController>()) {
      return ProfileController.to.language.value == 'en' ? 'en' : 'pt';
    }
    return (Get.locale?.languageCode ?? 'pt') == 'en' ? 'en' : 'pt';
  }

  @visibleForTesting
  static String buildLanguageDirective(String langCode) {
    if (langCode == 'pt') {
      return '[IMPORTANT — App Language: Brazilian Portuguese (pt-BR). Reply in short, objective plain-text prose like a real personal trainer—no topics, headers, bold labels, or bullet lists. You MUST write your entire response in Portuguese (pt-BR), regardless of prior messages, context headers, or the user\'s question. When creating a new routine in routine_json, write routine and exercise names in Portuguese.]';
    }
    return '[IMPORTANT — App Language: English (en-US). Reply in short, objective plain-text prose like a real personal trainer—no topics, headers, bold labels, or bullet lists. You MUST write your entire response in English (en-US), regardless of prior messages or the user\'s question. When creating a new routine in routine_json, write routine and exercise names in English.]';
  }

  bool _isLimitReachedMessage(String msg) =>
      msg.startsWith('Coach Albert limit usage reached') ||
      msg.startsWith('Limite de uso do Coach Albert atingido');

  String _limitReachedText(int hours) =>
      currentAppLanguage == 'pt'
          ? 'Limite de uso do Coach Albert atingido. Reinicia em $hours hora(s).'
          : 'Coach Albert limit usage reached. Resets in $hours hour(s).';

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
    if (!_isUserSignedIn || isLoading.value) return;
    if (question.trim().isEmpty) return;

    isLoading.value = true;
    errorMessage.value = null;
    _lastFailedQuestion = null;
    _lastFailedOption = null;

    final userMsg = CoachMessage(
      text: question,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
    );
    messages.add(userMsg);
    _saveHistory();

    // Critical red-flag emergency interceptor (0 tokens, 0 quota, immediate).
    final emergencyReply = CoachSafetyGuard.checkEmergency(
      question,
      lang: currentAppLanguage,
    );
    if (emergencyReply != null) {
      messages.add(CoachMessage(
        text: emergencyReply,
        sender: MessageSender.coach,
        timestamp: DateTime.now(),
      ));
      _saveHistory();
      isLoading.value = false;
      return;
    }

    if (_faqGateway != null) {
      final faqResult = await _faqGateway!.tryAnswer(question);
      final handled = faqResult.fold(
        (failure) {
          debugPrint('CoachController FAQ error: ${failure.message}');
          if (_isLimitReachedMessage(failure.message)) {
            messages.add(CoachMessage(
              text: failure.message,
              sender: MessageSender.coach,
              timestamp: DateTime.now(),
              isError: true,
            ));
            _saveHistory();
          } else {
            _lastFailedQuestion = question;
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
          text: _limitReachedText(hours),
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
    final catalogBlock = ExerciseCatalog.instance.formatPromptBlock();
    final langHeader = buildLanguageDirective(currentAppLanguage);
    final promptHeaders = <String>[
      langHeader,
      if (contextSummary.isNotEmpty) '[Context: $contextSummary]',
      if (kbBlock.isNotEmpty) kbBlock,
      if (catalogBlock.isNotEmpty) catalogBlock,
    ];
    final prompt = '${promptHeaders.join('\n')}\n\n$question';
    final result = await askCoachQuestion(
      AskCoachQuestionParams(question: prompt, history: priorHistory),
    );
    var shouldRecordUsage = false;
    result.fold(
      (failure) {
        debugPrint('CoachController error: ${failure.message}');
        _lastFailedQuestion = question;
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
        shouldRecordUsage = true;
      },
    );
    if (shouldRecordUsage && usageDataSource != null) {
      await usageDataSource!.recordQuestion();
    }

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

  @visibleForTesting
  static ({String cleanText, Map<String, dynamic>? routine})
      extractSuggestedRoutine(String raw) {
    Map<String, dynamic>? parsedRoutine;
    var working = raw;

    Map<String, dynamic>? tryDecodeRoutine(String candidate) {
      try {
        final decoded = jsonDecode(candidate.trim());
        Map<String, dynamic>? map;
        if (decoded is Map) {
          map = Map<String, dynamic>.from(decoded);
        } else if (decoded is List) {
          final firstMap = decoded.whereType<Map>().firstOrNull;
          if (firstMap != null) {
            map = Map<String, dynamic>.from(firstMap);
          }
        }
        if (map == null) return null;
        final exercises = map['exercises'];
        final hasExercises = exercises is List &&
            exercises.any((e) =>
                e is Map && (e['name'] as String? ?? '').trim().isNotEmpty);
        return hasExercises ? map : null;
      } catch (_) {
        return null;
      }
    }

    // 1. Extract and ALWAYS strip any fenced ```routine_json or ```json blocks
    final fencedRegex = RegExp(
      r'```(?:routine_json|json)?\s*([\s\S]*?)\s*```',
      caseSensitive: false,
    );
    for (final match in fencedRegex.allMatches(working)) {
      final inner = (match.group(1) ?? '').trim();
      if (inner.startsWith('{') || inner.startsWith('[')) {
        parsedRoutine ??= tryDecodeRoutine(inner);
      }
    }
    working = working.replaceAllMapped(fencedRegex, (match) {
      final inner = (match.group(1) ?? '').trim();
      if (inner.startsWith('{') || inner.startsWith('[')) return '';
      return match.group(0) ?? '';
    });

    // 2. Strip any unclosed trailing ```routine_json / ```json block (if output truncated)
    final unclosedFence = RegExp(
      r'```(?:routine_json|json)\s*[\s\S]*$',
      caseSensitive: false,
    );
    working = working.replaceAll(unclosedFence, '');

    // 3. Catch bare trailing JSON object/array with "action" + "exercises" (no backticks)
    final bareJsonRegex = RegExp(
      r'(\{\s*"action"\s*:\s*"(?:create|update)"[\s\S]*\}|\[\s*\{\s*"action"\s*:[\s\S]*\]\s*)\s*$',
    );
    final bareMatch = bareJsonRegex.firstMatch(working);
    if (bareMatch != null) {
      parsedRoutine ??= tryDecodeRoutine(bareMatch.group(1)!);
      working = working.replaceRange(bareMatch.start, bareMatch.end, '');
    }

    // 4. If the entire response was raw JSON with no prose, provide a friendly summary
    var cleanText = working.trim();
    if (cleanText.isEmpty && parsedRoutine != null) {
      final rName =
          (parsedRoutine['name'] as String? ?? 'Workout').trim();
      cleanText = (Get.locale?.languageCode ?? 'pt') == 'en'
          ? 'I put together a suggestion for "$rName". Tap below to review it.'
          : 'Preparei uma sugestão para o treino "$rName". Toque abaixo para visualizar.';
    }

    return (cleanText: cleanText, routine: parsedRoutine);
  }

  ({String cleanText, Map<String, dynamic>? routine}) _extractSuggestedRoutine(
          String raw) =>
      extractSuggestedRoutine(raw);

  Future<void> applySuggestedRoutine(
    BuildContext context,
    Map<String, dynamic> routineData,
  ) async {
    final action = (routineData['action'] as String? ?? 'create').toLowerCase();
    final targetName = (routineData['targetName'] as String? ?? '').trim();
    final name = (routineData['name'] as String? ?? 'Coach Routine').trim();
    final rawExercises = routineData['exercises'] as List? ?? const [];
    final exercises = rawExercises.whereType<Map>().map((e) {
      final rawName = (e['name'] as String? ?? 'Exercise').trim();
      return ExerciseCatalog.instance.resolveToExercise(
        name: rawName,
        sets: (e['sets'] as num?)?.toInt() ?? 3,
        reps: (e['reps'] as num?)?.toInt() ?? 10,
        kg: (e['weight'] as num?)?.toDouble() ?? 0.0,
        catalogId: e['catalogId'] as String?,
        muscleGroup: e['muscleGroup'] as String?,
        equipment: e['equipment'] as String?,
        imageUrl: e['imageUrl'] as String?,
        videoUrl: e['videoUrl'] as String?,
        isCustom: e['isCustom'] as bool?,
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

  List<Routine> _currentRoutines() {
    if (Get.isRegistered<WorkoutsController>()) {
      return WorkoutsController.to.routines.toList();
    }
    return boxRoutines.values.whereType<Routine>().toList();
  }

  List<WorkoutSession> _finishedSessions() => boxWorkoutSessions.values
      .whereType<WorkoutSession>()
      .where((s) => s.finishedAt != null)
      .toList();

  bool get hasSavedRoutines =>
      _currentRoutines().any((r) => r.exercises.isNotEmpty);

  Future<void> runSuggestOption(CoachSuggestOption option) async {
    if (!_isUserSignedIn || isLoading.value) return;

    errorMessage.value = null;
    _lastFailedQuestion = null;
    _lastFailedOption = null;
    final appLang = currentAppLanguage;
    final isPt = appLang == 'pt';
    final routines = _currentRoutines();
    final sessions = _finishedSessions();
    final limitations = _onboardingProfile?.limitations ?? const <String>[];

    if (option == CoachSuggestOption.warmUp) {
      final nextDue = CoachSuggestService.pickNextDueRoutine(routines, sessions);
      final wu = CoachSuggestService.buildZeroTokenWarmUp(
        nextRoutine: nextDue,
        isPt: isPt,
      );
      final now = DateTime.now();
      messages.add(CoachMessage(
        text: wu.userMessage,
        sender: MessageSender.user,
        timestamp: now,
      ));
      messages.add(CoachMessage(
        text: wu.coachReply,
        sender: MessageSender.coach,
        timestamp: now.add(const Duration(milliseconds: 50)),
      ));
      await _saveHistory();
      await cacheDataSource?.bumpStat('static');
      await cacheDataSource?.recordTokensSaved(280);
      return;
    }

    isLoading.value = true;

    final built = CoachSuggestService.buildSuggestPrompt(
      option: option,
      routines: routines,
      finishedSessions: sessions,
      limitations: limitations,
      isPt: isPt,
    );

    messages.add(CoachMessage(
      text: built.userMessage,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
    ));
    _saveHistory();

    if (usageDataSource != null) {
      final quota = await usageDataSource!.checkQuota();
      if (!quota.allowed) {
        final hours = (quota.resetsIn?.inHours ?? 0) + 1;
        messages.add(CoachMessage(
          text: _limitReachedText(hours),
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
    final kbBlock = _retrieveKnowledgeBlock(built.userMessage);
    final catalogBlock = ExerciseCatalog.instance.formatPromptBlock();
    final headers = <String>[
      buildLanguageDirective(appLang),
      if (contextSummary.isNotEmpty) '[Context: $contextSummary]',
      if (kbBlock.isNotEmpty) kbBlock,
      if (catalogBlock.isNotEmpty) catalogBlock,
    ];
    final prompt = '${headers.join('\n')}\n\n${built.llmPrompt}';

    final result = await askCoachQuestion(
      AskCoachQuestionParams(question: prompt, history: priorHistory),
    );
    var shouldRecordUsage = false;
    result.fold(
      (failure) {
        debugPrint('CoachController suggest option error: ${failure.message}');
        _lastFailedOption = option;
        errorMessage.value = failure.message;
      },
      (answer) {
        final parsed = _extractSuggestedRoutine(answer.text);
        final clean = parsed.cleanText.trim();
        messages.add(CoachMessage(
          text: clean,
          sender: MessageSender.coach,
          timestamp: answer.timestamp,
          suggestedRoutine: parsed.routine,
        ));
        _saveHistory();
        shouldRecordUsage = true;
      },
    );
    if (shouldRecordUsage && usageDataSource != null) {
      await usageDataSource!.recordQuestion();
    }

    isLoading.value = false;
  }

  Future<void> suggestNextWorkout({
    required String goal,
    required List<Workout> recentWorkouts,
  }) =>
      runSuggestOption(CoachSuggestOption.nextWorkout);

  @visibleForTesting
  static Map<String, dynamic> buildReportPayload({
    required String uid,
    required String messageText,
    required String reason,
    required String lang,
    String note = '',
  }) {
    final trimmedReason = reason.trim();
    final safeReason = trimmedReason.length > 100
        ? trimmedReason.substring(0, 100)
        : (trimmedReason.isEmpty ? 'Other' : trimmedReason);
    final safeMessage = messageText.length > 3800
        ? messageText.substring(0, 3800)
        : messageText;
    final trimmedNote = note.trim();
    final safeNote =
        trimmedNote.length > 500 ? trimmedNote.substring(0, 500) : trimmedNote;
    return {
      'uid': uid,
      'reason': safeReason,
      'messageText': safeMessage,
      if (safeNote.isNotEmpty) 'note': safeNote,
      'language': lang,
      'appVersion': '1.0.0',
    };
  }

  Future<bool> reportCoachMessage({
    required String messageText,
    required String reason,
    String note = '',
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return false;
    try {
      final payload = buildReportPayload(
        uid: uid,
        messageText: messageText,
        reason: reason,
        lang: currentAppLanguage,
        note: note,
      );
      await FirebaseFirestore.instance.collection('coach_reports').add({
        ...payload,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint('Error submitting AI message report: $e');
      return false;
    }
  }
}
