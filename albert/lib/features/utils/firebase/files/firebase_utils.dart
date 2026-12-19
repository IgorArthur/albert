import 'firebase_options.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Optional compile-time debug token (`--dart-define=APP_CHECK_DEBUG_TOKEN=...`).
/// Never bundled in `.env` so production APKs/AABs cannot leak a debug secret.
const String _kAppCheckDebugToken =
    String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');

Future<void> initFirebase() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? AndroidDebugProvider(
            debugToken: _kAppCheckDebugToken.trim().isNotEmpty
                ? _kAppCheckDebugToken.trim()
                : null,
          )
        : const AndroidPlayIntegrityProvider(),
  );
  await GoogleSignIn.instance.initialize(
    serverClientId: dotenv.env['SERVER_CLIENT_ID'],
  );
}
