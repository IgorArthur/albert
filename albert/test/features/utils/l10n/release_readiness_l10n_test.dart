import 'package:albert/features/coach/presentation/controllers/coach_controller.dart';
import 'package:albert/features/profile/data/services/account_deletion_service.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTranslations EN/PT parity', () {
    final maps = AppTranslations().keys;
    final en = maps['en_US']!;
    final pt = maps['pt_BR']!;

    test('en_US and pt_BR define the exact same keys with no empty strings', () {
      expect(en.keys.toSet().difference(pt.keys.toSet()), isEmpty);
      expect(pt.keys.toSet().difference(en.keys.toSet()), isEmpty);
      for (final entry in en.entries) {
        expect(entry.value.trim(), isNotEmpty, reason: 'Empty EN key: ${entry.key}');
      }
      for (final entry in pt.entries) {
        expect(entry.value.trim(), isNotEmpty, reason: 'Empty PT key: ${entry.key}');
      }
    });

    test('translations never leak internal "Logged to Hive" debug strings', () {
      for (final entry in en.entries) {
        expect(
          entry.value.toLowerCase(),
          isNot(contains('logged to hive')),
          reason: 'Internal DB leak in EN key: ${entry.key}',
        );
      }
      for (final entry in pt.entries) {
        expect(
          entry.value.toLowerCase(),
          isNot(contains('logged to hive')),
          reason: 'Internal DB leak in PT key: ${entry.key}',
        );
      }
    });
  });

  group('Google Play AI Report & Account Deletion contracts', () {
    test('buildReportPayload enforces Firestore security rule size limits', () {
      final longMsg = 'a' * 5000;
      final longReason = 'r' * 200;
      final payload = CoachController.buildReportPayload(
        uid: 'user_123',
        messageText: longMsg,
        reason: longReason,
        lang: 'pt',
        note: '  optional note  ',
      );

      expect(payload['uid'], 'user_123');
      expect((payload['reason'] as String).length, lessThanOrEqualTo(100));
      expect((payload['messageText'] as String).length, lessThanOrEqualTo(4000));
      expect(payload['note'], 'optional note');
      expect(payload['language'], 'pt');
    });

    test('AccountDeletionService covers all user Firestore subcollections', () {
      expect(
        AccountDeletionService.userSubcollections,
        containsAll([
          'routines',
          'sessions',
          'workouts',
          'progress',
          'onboarding',
          'coach',
        ]),
      );
    });
  });
}
