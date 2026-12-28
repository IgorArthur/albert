import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Wraps a [FirebaseAppCheck] delegate so client-side Play Integrity / DeviceCheck
/// token-exchange errors do not crash `firebase_ai` before sending the request.
///
/// Why this exists:
/// In `firebase_ai` (`v3.14.1`), `BaseModel.firebaseTokens` awaits
/// `effectiveAppCheck.getToken()` without a `try / catch`. Unlike native
/// `cloud_firestore` and `firebase_storage`—which swallow client-side attestation
/// failures and let Firebase's server-side App Check `UNENFORCED` / `ENFORCED`
/// policy decide—`firebase_ai` throws `FirebaseException: 403 App attestation failed.`
/// on the client before any HTTP request reaches `firebasevertexai.googleapis.com`.
///
/// When attestation succeeds, [getToken] returns the real Play Integrity / App Check
/// JWT untouched so `X-Firebase-AppCheck` headers, metrics, and server-side
/// enforcement work at 100% fidelity. When attestation throws on an uncertified or
/// propagating tester device, [getToken] logs a non-fatal warning and returns `null`,
/// allowing the request to proceed and deferring enforcement to Firebase's backend.
class ResilientFirebaseAppCheck implements FirebaseAppCheck {
  ResilientFirebaseAppCheck(this._delegate);

  final FirebaseAppCheck _delegate;

  @override
  FirebaseApp get app => _delegate.app;

  @override
  set app(FirebaseApp value) {
    _delegate.app = value;
  }

  @override
  Map<dynamic, dynamic> get pluginConstants => _delegate.pluginConstants;

  @override
  Future<void> activate({
    @Deprecated(
      'Use providerWeb instead. '
      'This parameter will be removed in a future major release.',
    )
    WebProvider? webProvider,
    WebProvider? providerWeb,
    @Deprecated(
      'Use providerAndroid instead. '
      'This parameter will be removed in a future major release.',
    )
    AndroidProvider androidProvider = AndroidProvider.playIntegrity,
    @Deprecated(
      'Use providerApple instead. '
      'This parameter will be removed in a future major release.',
    )
    AppleProvider appleProvider = AppleProvider.deviceCheck,
    AndroidAppCheckProvider providerAndroid =
        const AndroidPlayIntegrityProvider(),
    AppleAppCheckProvider providerApple = const AppleDeviceCheckProvider(),
    WindowsAppCheckProvider providerWindows = const WindowsDebugProvider(),
  }) {
    return _delegate.activate(
      // ignore: deprecated_member_use
      webProvider: webProvider,
      providerWeb: providerWeb,
      // ignore: deprecated_member_use
      androidProvider: androidProvider,
      // ignore: deprecated_member_use
      appleProvider: appleProvider,
      providerAndroid: providerAndroid,
      providerApple: providerApple,
      providerWindows: providerWindows,
    );
  }

  @override
  Future<String?> getToken([bool? forceRefresh]) async {
    try {
      return await _delegate.getToken(forceRefresh);
    } catch (e) {
      debugPrint('ResilientFirebaseAppCheck.getToken non-fatal warning: $e');
      return null;
    }
  }

  @override
  Future<void> setTokenAutoRefreshEnabled(bool isTokenAutoRefreshEnabled) {
    return _delegate.setTokenAutoRefreshEnabled(isTokenAutoRefreshEnabled);
  }

  @override
  Future<String> getLimitedUseToken() async {
    try {
      return await _delegate.getLimitedUseToken();
    } catch (e) {
      debugPrint(
        'ResilientFirebaseAppCheck.getLimitedUseToken non-fatal warning: $e',
      );
      return '';
    }
  }

  @override
  Stream<String?> get onTokenChange => _delegate.onTokenChange;
}

/// Creates a [FirebaseAI] Google AI client configured with [ResilientFirebaseAppCheck].
///
/// Note on `@Deprecated` suppression: `firebase_ai` (`v3.14.1`) deprecates the
/// explicit `appCheck:` parameter in favor of looking up `FirebaseAppCheck` from
/// `FirebaseApp.getService<FirebaseAppCheck>()`, but `BaseModel.firebaseTokens`
/// still calls `effectiveAppCheck.getToken()` without a `try / catch`, crashing
/// client-side when App Check is `UNENFORCED` and Play Integrity fails on a tester
/// device. Passing [ResilientFirebaseAppCheck] explicitly is required until
/// `firebase_ai` handles `UNENFORCED` attestation errors natively.
FirebaseAI createAlbertFirebaseAI({
  FirebaseApp? app,
  FirebaseAppCheck? appCheck,
  FirebaseAuth? auth,
}) {
  final targetAppCheck = appCheck ??
      (app != null
          ? FirebaseAppCheck.instanceFor(app: app)
          : FirebaseAppCheck.instance);
  final resilientAppCheck = targetAppCheck is ResilientFirebaseAppCheck
      ? targetAppCheck
      : ResilientFirebaseAppCheck(targetAppCheck);

  final instance = FirebaseAI.googleAI(
    app: app,
    // ignore: deprecated_member_use
    appCheck: resilientAppCheck,
    // ignore: deprecated_member_use
    auth: auth,
  );
  if (instance.appCheck is! ResilientFirebaseAppCheck) {
    instance.appCheck = resilientAppCheck;
  }
  return instance;
}
