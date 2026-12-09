import 'package:albert/features/coach/domain/services/text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TextNormalizer', () {
    test('tokenize strips diacritics, lowercases, and stems simple plurals', () {
      expect(
        tokenize('Exercícios para INICIANTES!'),
        equals(['exercicio', 'para', 'iniciante']),
      );
      expect(
        tokenize('Exercises for BEGINNERS?'),
        equals(['exercise', 'for', 'beginner']),
      );
      expect(tokenize('bench press'), equals(['bench', 'press']));
    });

    test('grams generates unigrams, bigrams, and trigrams', () {
      final g = grams(['romanian', 'deadlift', 'form']);
      expect(g, containsAll(['romanian', 'deadlift', 'form']));
      expect(g, containsAll(['romanian deadlift', 'deadlift form']));
      expect(g, contains('romanian deadlift form'));
    });

    test('normalizePhrase joins normalized tokens with spaces', () {
      expect(normalizePhrase('  Pull-Ups! '), equals('pull ups'));
    });
  });
}
