import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart' hide ServerException;
import '../../../../core/error/exceptions.dart';
import '../../../workouts/domain/entities/workout.dart';
import '../../domain/entities/workout_suggestion.dart';
import '../../domain/entities/workout_evaluation.dart';
import '../../domain/entities/coach_message.dart';

abstract class CoachRemoteDataSource {
  Future<WorkoutSuggestion> getWorkoutSuggestion({
    required String goal,
    required List<Workout> recentWorkouts,
  });
  Future<WorkoutEvaluation> evaluateWorkout(Workout workout);
  Future<String> askQuestion({
    required String question,
    required List<CoachMessage> history,
  });

  Future<String> askCanonical(String prompt);
}

class CoachRemoteDataSourceImpl implements CoachRemoteDataSource {
  final GenerativeModel model;
  final void Function(int promptTokens, int outputTokens)? onTokenUsage;

  CoachRemoteDataSourceImpl(this.model, {this.onTokenUsage});

  void _reportUsage(GenerateContentResponse response) {
    final cb = onTokenUsage;
    if (cb == null) return;
    final meta = response.usageMetadata;
    cb(meta?.promptTokenCount ?? 0, meta?.candidatesTokenCount ?? 0);
  }

  @override
  Future<WorkoutSuggestion> getWorkoutSuggestion({
    required String goal,
    required List<Workout> recentWorkouts,
  }) async {
    try {
      final history = recentWorkouts
          .map((w) => '${w.exerciseName}: ${w.sets}x${w.reps} at ${w.weightKg}kg on ${w.date}')
          .join('\n');

      final prompt = '''
Goal: $goal
Recent workout history:
$history

Suggest the next workout. Respond ONLY as JSON with keys:
exerciseName (string), sets (int), reps (int), reasoning (string).
''';

      final response = await model.generateContent([Content.text(prompt)]);
      _reportUsage(response);
      final text = response.text ?? '{}';
      final cleanedText = _stripCodeFences(text);
      final json = jsonDecode(cleanedText);

      return WorkoutSuggestion(
        exerciseName: json['exerciseName'] as String? ?? 'Custom Exercise',
        sets: json['sets'] as int? ?? 3,
        reps: json['reps'] as int? ?? 10,
        reasoning: json['reasoning'] as String? ?? '',
      );
    } catch (e) {
      throw ServerException('Coach AI error: $e');
    }
  }

  @override
  Future<WorkoutEvaluation> evaluateWorkout(Workout workout) async {
    try {
      final prompt = '''
Evaluate this workout: ${workout.exerciseName}, ${workout.sets} sets of ${workout.reps} reps at ${workout.weightKg}kg.

Respond ONLY as JSON with keys:
summary (string), improvementTips (array of strings), qualityScore (int 0-100).
''';

      final response = await model.generateContent([Content.text(prompt)]);
      _reportUsage(response);
      final text = response.text ?? '{}';
      final cleanedText = _stripCodeFences(text);
      final json = jsonDecode(cleanedText);

      return WorkoutEvaluation(
        summary: json['summary'] as String? ?? '',
        improvementTips: List<String>.from(json['improvementTips'] as List? ?? []),
        qualityScore: json['qualityScore'] as int? ?? 50,
      );
    } catch (e) {
      throw ServerException('Coach AI error: $e');
    }
  }

  @override
  Future<String> askQuestion({
    required String question,
    required List<CoachMessage> history,
  }) async {
    try {
      final chatHistory = history
          .map((m) => Content(m.sender == MessageSender.user ? 'user' : 'model', [TextPart(m.text)]))
          .toList();

      final chat = model.startChat(history: chatHistory);
      final response = await chat.sendMessage(Content.text(question));
      _reportUsage(response);
      return response.text ?? '';
    } catch (e) {
      throw ServerException('Coach AI error: $e');
    }
  }

  @override
  Future<String> askCanonical(String prompt) async {
    try {
      final response = await model.generateContent(
        [
          Content.text(
            'You are Coach Albert, a real-life personal trainer grounded in '
            'biological individuality. Give general guidance only. Reply in '
            '1-3 short, objective plain-text sentences (max 80 words) with zero '
            'filler. Do NOT divide into topics or use headings, bold text, bullet '
            'points, or numbered lists. Never address the user by name or refer '
            'to personal data. Baselines when relevant: 4-6 exercises/session '
            '(60-75% compounds first, 25-40% isolations last); hypertrophy '
            '3-4x6-12, strength 3-5x3-6 (explosive concentric), fat loss '
            '2-4x8-15; rest 2-3m compounds (up to 5-6m heavy strength), 1-2m '
            'isolations; beginners use light loads and stop far from failure; '
            'warm-up uses dynamic mobility + 1-2 sets @ 40-60% load; protein '
            '1.6-2.2 g/kg/d (2.0-2.4 in deficit), water ~35 mL/kg/d, cutting '
            '-300-500 kcal, bulking +200-400 kcal (briefly mention a nutritionist '
            'for custom diets or physician/physio for persistent pain when relevant).\n\n$prompt',
          ),
        ],
        generationConfig: GenerationConfig(
          maxOutputTokens: 220,
          temperature: 0.3,
        ),
      );
      _reportUsage(response);
      return response.text?.trim() ?? '';
    } catch (e) {
      throw ServerException('Coach AI error: $e');
    }
  }

  String _stripCodeFences(String text) =>
      text.replaceAll('```json', '').replaceAll('```', '').trim();
}
