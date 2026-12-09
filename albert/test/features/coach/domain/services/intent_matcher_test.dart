import 'dart:io';

import 'package:albert/features/coach/data/datasources/coach_intent_catalog_datasource.dart';
import 'package:albert/features/coach/domain/services/intent_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late IntentMatcher matcher;
  late int version;

  setUpAll(() {
    final raw = File('assets/data/coach_intents.json').readAsStringSync();
    final catalog = CoachIntentCatalogDataSource().parseJson(raw);
    version = catalog.version;
    matcher = IntentMatcher(catalog);
  });

  group('IntentMatcher — same key equivalence', () {
    final cases = <({String lang, List<String> inputs, String expectedBody})>[
      (
        lang: 'en',
        inputs: [
          'give me starter exercises',
          'i want exercises for starters',
          'beginner exercises please',
          'Exercises for BEGINNERS?',
        ],
        expectedBody: 'en|exercise_recommendation|level=beginner',
      ),
      (
        lang: 'pt',
        inputs: [
          'exercícios para iniciantes',
          'quero exercícios pra quem está começando',
          'me dá exercícios de iniciante',
        ],
        expectedBody: 'pt|exercise_recommendation|level=beginner',
      ),
      (
        lang: 'en',
        inputs: [
          'how much protein per kg do I need',
          'daily protein intake',
          'how many grams of protein a day',
        ],
        expectedBody: 'en|protein_intake|',
      ),
      (
        lang: 'en',
        inputs: [
          'how to do a squat',
          'squat form',
          'proper squat technique',
        ],
        expectedBody: 'en|exercise_technique|exercise=squat',
      ),
      (
        lang: 'pt',
        inputs: [
          'como fazer agachamento',
          'agachamento correto',
        ],
        expectedBody: 'pt|exercise_technique|exercise=squat',
      ),
    ];

    for (final c in cases) {
      test('produces ${c.expectedBody}', () {
        for (final input in c.inputs) {
          final m = matcher.match(input, fallbackLang: c.lang);
          expect(m, isNotNull, reason: 'Failed to match: "$input"');
          expect(
            m!.cacheKey(version),
            equals('v$version|${c.expectedBody}'),
            reason: 'Wrong key for: "$input"',
          );
        }
      });
    }
  });

  group('IntentMatcher — distinct keys', () {
    test('produces different keys for different slots/intents', () {
      final pairs = [
        ('chest exercises for beginners', 'chest exercises for advanced'),
        ('how to squat', 'how to deadlift'),
        ('is creatine safe', 'how to take creatine'),
        ('romanian deadlift form', 'deadlift form'),
      ];
      for (final (a, b) in pairs) {
        final ma = matcher.match(a, fallbackLang: 'en');
        final mb = matcher.match(b, fallbackLang: 'en');
        expect(ma, isNotNull, reason: 'Failed to match "$a"');
        expect(mb, isNotNull, reason: 'Failed to match "$b"');
        expect(ma!.cacheKey(version), isNot(equals(mb!.cacheKey(version))));
      }
    });
  });

  group('IntentMatcher — must return null', () {
    final nullInputs = [
      'exercises',
      'beginner and advanced exercises',
      'how to bench press and squat',
      'exercises for beginners but my knee hurts',
      'how many calories should I eat at 80kg',
      'what should I eat today',
      'how is my routine',
      'tell me a joke',
      'one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty',
    ];

    for (final input in nullInputs) {
      test('returns null for "$input"', () {
        expect(matcher.match(input, fallbackLang: 'en'), isNull);
      });
    }
  });
}
