import 'firebase_options.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_sign_in/google_sign_in.dart';

Future<void> initFirebase() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final debugToken = dotenv.env['APP_CHECK_DEBUG_TOKEN']?.trim();
  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? AndroidDebugProvider(
            debugToken:
                (debugToken != null && debugToken.isNotEmpty) ? debugToken : null,
          )
        : const AndroidPlayIntegrityProvider(),
  );
  await GoogleSignIn.instance.initialize(
    serverClientId: dotenv.env['SERVER_CLIENT_ID'],
  );
}
