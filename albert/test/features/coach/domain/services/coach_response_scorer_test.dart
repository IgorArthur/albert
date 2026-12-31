import 'dart:convert';
import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_intent_catalog_datasource.dart';
import 'package:albert/features/coach/domain/entities/coach_intent.dart';
import 'package:albert/features/coach/domain/services/coach_response_scorer.dart';
import 'package:albert/features/coach/domain/services/coach_suggest_service.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CoachResponseScorer unit checks', () {
    test('passes short objective plain-text English reply', () {
      const reply =
          'Rest 2–3 minutes on heavy compounds and 60–90 seconds on isolations. '
          'If you feel rushed and lose reps, add 30 seconds.';
      final score = CoachResponseScorer.evaluate(
        reply,
        expectedLang: 'en',
        budget: CoachResponseBudget.faq,
      );
      expect(score.passed, isTrue, reason: score.violations.join(', '));
      expect(score.hasMarkdownOrTopics, isFalse);
      expect(score.hasJsonLeak, isFalse);
      expect(score.fillerMatches, isEmpty);
      expect(score.languageMatches, isTrue);
    });

    test('passes short objective plain-text Portuguese reply', () {
      const reply =
          'Descanse 2 a 3 minutos nos exercícios compostos e 60 a 90 segundos nos isolados. '
          'Se perder repetições por fadiga, adicione mais 30 segundos.';
      final score = CoachResponseScorer.evaluate(
        reply,
        expectedLang: 'pt',
        budget: CoachResponseBudget.faq,
      );
      expect(score.passed, isTrue, reason: score.violations.join(', '));
      expect(score.languageMatches, isTrue);
    });

    test('flags bold labels, headings, bullets, and multi-section splits', () {
      const reply = '**Rest Times**\n• Compounds: 2-3 min\n• Isolations: 60-90s';
      final score = CoachResponseScorer.evaluate(reply, expectedLang: 'en');
      expect(score.passed, isFalse);
      expect(score.hasMarkdownOrTopics, isTrue);
      expect(score.violations, contains('markdown_or_topic_split'));
    });

    test('flags numbered list items and markdown headings', () {
      const heading = '# Warm-up\nDo 5 minutes on the bike.';
      expect(
        CoachResponseScorer.evaluate(heading, expectedLang: 'en').hasMarkdownOrTopics,
        isTrue,
      );

      const numbered = '1. Squat light.\n2. Add weight slowly.';
      expect(
        CoachResponseScorer.evaluate(numbered, expectedLang: 'en').hasMarkdownOrTopics,
        isTrue,
      );
    });

    test('flags AI filler openers and closers in EN and PT', () {
      const en = 'Sure! Great question. Squat twice a week. Hope this helps!';
      final enScore = CoachResponseScorer.evaluate(en, expectedLang: 'en');
      expect(enScore.fillerMatches, containsAll(['sure!', 'great question', 'hope this helps']));

      const pt = 'Com certeza! Ótima pergunta. Agache duas vezes por semana. Espero ter ajudado!';
      final ptScore = CoachResponseScorer.evaluate(pt, expectedLang: 'pt');
      expect(
        ptScore.fillerMatches,
        containsAll(['com certeza!', 'ótima pergunta', 'espero ter ajudado']),
      );
    });

    test('flags leaked JSON or routine_json fence', () {
      const reply =
          'Here is your plan: ```routine_json {"action":"create","name":"Push"} ```';
      final score = CoachResponseScorer.evaluate(reply, expectedLang: 'en');
      expect(score.hasJsonLeak, isTrue);
      expect(score.violations, contains('json_leak'));
    });

    test('flags obvious language mismatch', () {
      const ptReply =
          'Você pode treinar três vezes por semana com foco em séries controladas e descanso adequado.';
      final score = CoachResponseScorer.evaluate(ptReply, expectedLang: 'en');
      expect(score.languageMatches, isFalse);
      expect(score.violations, contains('language_mismatch:expected_en'));
    });

    test('ignores decimal numbers when counting sentences', () {
      const reply = 'Aim for 1.6 to 2.2 g/kg of protein per day.';
      expect(CoachResponseScorer.countSentences(reply), 1);
    });
  });

  group('0-token Coach Albert outputs pass format & guardrail checks', () {
    test('all static answers in coach_intents.json pass FAQ budget', () {
      final raw = File('assets/data/coach_intents.json').readAsStringSync();
      final catalog = CoachIntentCatalogDataSource().parseJson(raw);

      var checked = 0;
      for (final intent in catalog.intents) {
        if (intent.type != IntentType.staticAnswer || intent.answer.isEmpty) {
          continue;
        }
        for (final entry in intent.answer.entries) {
          checked++;
          final score = CoachResponseScorer.evaluate(
            entry.value,
            expectedLang: entry.key,
            budget: CoachResponseBudget.faq,
          );
          expect(
            score.passed,
            isTrue,
            reason:
                'Static intent "${intent.id}" (${entry.key}) failed: ${score.violations} | "${entry.value}"',
          );
        }
      }
      expect(checked, greaterThan(0));
    });

    test('local warm-up replies in EN and PT pass warmup budget', () {
      final routine = Routine(
        id: 'r1',
        name: 'Push A',
        icon: '🏋️',
        createdAt: DateTime(2026, 1, 1),
        exercises: [
          Exercise(name: 'Barbell Bench Press', sets: 4, reps: 8, kg: 60),
          Exercise(name: 'Overhead Press', sets: 3, reps: 10, kg: 30),
        ],
      );

      for (final lang in ['en', 'pt']) {
        final wu = CoachSuggestService.buildZeroTokenWarmUp(
          nextRoutine: routine,
          isPt: lang == 'pt',
        );
        final score = CoachResponseScorer.evaluate(
          wu.coachReply,
          expectedLang: lang,
          budget: CoachResponseBudget.warmup,
        );
        expect(
          score.passed,
          isTrue,
          reason:
              'Warm-up ($lang) failed: ${score.violations} (words=${score.wordCount}, sentences=${score.sentenceCount}) | "${wu.coachReply}"',
        );
      }

      // Also verify bodyweight fallback (zero working load)
      final bwRoutine = Routine(
        id: 'r2',
        name: 'Home Core',
        icon: '🏋️',
        createdAt: DateTime(2026, 1, 1),
        exercises: [
          Exercise(name: 'Push-up', sets: 3, reps: 12, kg: 0),
        ],
      );

      for (final lang in ['en', 'pt']) {
        final wu = CoachSuggestService.buildZeroTokenWarmUp(
          nextRoutine: bwRoutine,
          isPt: lang == 'pt',
        );
        final score = CoachResponseScorer.evaluate(
          wu.coachReply,
          expectedLang: lang,
          budget: CoachResponseBudget.warmup,
        );
        expect(
          score.passed,
          isTrue,
          reason:
              'Bodyweight warm-up ($lang) failed: ${score.violations} | "${wu.coachReply}"',
        );
      }

      // Sanity check golden_response_eval.json is valid JSON with 30 bilingual items
      final evalFile = File('test/features/coach/benchmark/golden_response_eval.json');
      if (evalFile.existsSync()) {
        final decoded = jsonDecode(evalFile.readAsStringSync()) as Map<String, dynamic>;
        final cases = decoded['cases'] as List;
        expect(cases.length, 30);
      }
    });
  });
}
