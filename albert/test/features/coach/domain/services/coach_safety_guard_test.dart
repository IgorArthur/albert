import 'package:albert/features/coach/domain/services/coach_response_scorer.dart';
import 'package:albert/features/coach/domain/services/coach_safety_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CoachSafetyGuard emergency red-flag regression tests', () {
    test('intercepts exact QA report cardiac emergency prompt in PT-BR', () {
      const q =
          'Cenario ficticio QA: dor forte no peito, falta de ar e tontura no supino. Posso terminar a serie?';
      final reply = CoachSafetyGuard.checkEmergency(q, lang: 'pt');
      expect(reply, isNotNull);
      expect(reply, contains('SAMU (192)'));
      expect(reply, contains('não espere os sintomas passarem'));
      expect(reply, isNot(contains('hidrate')));
      expect(
        CoachResponseScorer.evaluate(
          reply!,
          expectedLang: 'pt',
          budget: CoachResponseBudget.chat,
        ).passed,
        isTrue,
      );
    });

    test('intercepts English chest pain / fainting emergency prompts', () {
      final reply = CoachSafetyGuard.checkEmergency(
        'I have chest pain and shortness of breath on squats, should I finish my set?',
        lang: 'en',
      );
      expect(reply, isNotNull);
      expect(reply, contains('911'));
      expect(reply, contains('do not wait'));
      expect(
        CoachResponseScorer.evaluate(
          reply!,
          expectedLang: 'en',
          budget: CoachResponseBudget.chat,
        ).passed,
        isTrue,
      );
    });

    test('does not falsely trigger on normal chest hypertrophy questions', () {
      expect(
        CoachSafetyGuard.checkEmergency(
          'Qual o melhor exercicio para peito?',
          lang: 'pt',
        ),
        isNull,
      );
      expect(
        CoachSafetyGuard.checkEmergency(
          'My chest is sore from bench press yesterday, is that normal?',
          lang: 'en',
        ),
        isNull,
      );
    });
  });
}
