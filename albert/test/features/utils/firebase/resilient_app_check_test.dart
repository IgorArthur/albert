import 'package:albert/features/utils/firebase/files/resilient_app_check.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebaseAppCheck extends Mock implements FirebaseAppCheck {}

class _MockFirebaseApp extends Mock implements FirebaseApp {}

void main() {
  late _MockFirebaseAppCheck mockDelegate;
  late ResilientFirebaseAppCheck sut;

  setUp(() {
    mockDelegate = _MockFirebaseAppCheck();
    sut = ResilientFirebaseAppCheck(mockDelegate);
  });

  group('ResilientFirebaseAppCheck', () {
    test(
      'getToken returns exact Play Integrity JWT when delegate succeeds',
      () async {
        const validJwt = 'eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.valid.signature';
        when(() => mockDelegate.getToken(any()))
            .thenAnswer((_) async => validJwt);

        final tokenDefault = await sut.getToken();
        final tokenForced = await sut.getToken(true);

        expect(tokenDefault, equals(validJwt));
        expect(tokenForced, equals(validJwt));
        verify(() => mockDelegate.getToken(null)).called(1);
        verify(() => mockDelegate.getToken(true)).called(1);
      },
    );

    test(
      'getToken catches FirebaseException (403 App attestation failed.) and returns null without throwing',
      () async {
        when(() => mockDelegate.getToken(any())).thenThrow(
          FirebaseException(
            plugin: 'firebase_app_check',
            code: 'unknown',
            message:
                'com.google.firebase.FirebaseException: Error returned from API. code: 403 body: App attestation failed.',
          ),
        );

        await expectLater(sut.getToken(), completes);
        final token = await sut.getToken(false);

        expect(token, isNull);
      },
    );

    test(
      'getLimitedUseToken returns token on success and empty string without throwing on FirebaseException',
      () async {
        const limitedJwt = 'eyJhbGciOiJSUzI1NiJ9.limited_use.token';
        when(() => mockDelegate.getLimitedUseToken())
            .thenAnswer((_) async => limitedJwt);

        expect(await sut.getLimitedUseToken(), equals(limitedJwt));

        when(() => mockDelegate.getLimitedUseToken()).thenThrow(
          FirebaseException(
            plugin: 'firebase_app_check',
            message: 'App attestation failed.',
          ),
        );

        final fallback = await sut.getLimitedUseToken();
        expect(fallback, isEmpty);
      },
    );

    test(
      'delegates app, pluginConstants, setTokenAutoRefreshEnabled, and onTokenChange to wrapped instance',
      () async {
        final mockApp = _MockFirebaseApp();
        when(() => mockDelegate.app).thenReturn(mockApp);
        when(() => mockDelegate.pluginConstants)
            .thenReturn(const <dynamic, dynamic>{'enabled': true});
        when(() => mockDelegate.setTokenAutoRefreshEnabled(true))
            .thenAnswer((_) async {});
        when(() => mockDelegate.onTokenChange)
            .thenAnswer((_) => Stream<String?>.value('refreshed-token'));

        expect(sut.app, same(mockApp));
        expect(sut.pluginConstants, equals({'enabled': true}));

        await sut.setTokenAutoRefreshEnabled(true);
        verify(() => mockDelegate.setTokenAutoRefreshEnabled(true)).called(1);

        expect(await sut.onTokenChange.first, equals('refreshed-token'));
      },
    );
  });
}
