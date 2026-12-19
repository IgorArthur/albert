import '../entities/coach_intent.dart';
import '../entities/intent_match.dart';

String buildCanonicalPrompt(CoachIntent intent, IntentMatch match) {
  var p = intent.prompt;
  for (final slot in intent.slots.keys) {
    p = p.replaceAll('{$slot}', (match.slots[slot] ?? 'any').replaceAll('_', ' '));
  }
  final langRule = match.lang == 'pt'
      ? 'IMPORTANT: Write your entire answer in Brazilian Portuguese (pt-BR).'
      : 'IMPORTANT: Write your entire answer in English (en-US).';
  final medicalNote = intent.medicalSensitive
      ? '\nIf relevant, end with one short line suggesting a qualified professional for individual cases.'
      : '';
  return '$p$medicalNote\n$langRule';
}
