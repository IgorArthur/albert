import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AccountDeletionService {
  AccountDeletionService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth,
        _firestore = firestore;

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  FirebaseAuth get _firebaseAuth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  /// Subcollections stored under `users/{uid}` in Cloud Firestore.
  static const List<String> userSubcollections = [
    'routines',
    'sessions',
    'workouts',
    'progress',
    'onboarding',
    'coach',
  ];

  /// Permanently deletes all Firestore user data and the Firebase Auth account.
  Future<void> deleteCurrentAccountAndData() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw StateError('No authenticated user to delete.');
    }

    // 1. Re-authenticate upfront if session is older than 4 minutes so we don't
    // wipe Firestore only to hit `requires-recent-login` on `user.delete()`.
    final lastSignIn = user.metadata.lastSignInTime;
    if (lastSignIn == null ||
        DateTime.now().difference(lastSignIn) > const Duration(minutes: 4)) {
      await _reauthenticateWithGoogle(user);
    }

    // 2. Delete all user subcollections + root user document while authenticated.
    await deleteUserFirestoreTree(_db, user.uid);

    // 3. Delete Firebase Authentication user record (with fallback re-auth).
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        await _reauthenticateWithGoogle(user);
        await user.delete();
      } else {
        rethrow;
      }
    }

    // 4. Ensure Google Sign-In session is cleared.
    try {
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('GoogleSignIn signOut after account delete: $e');
    }
  }

  @visibleForTesting
  static Future<void> deleteUserFirestoreTree(
    FirebaseFirestore db,
    String uid,
  ) async {
    if (uid.isEmpty) return;
    final userDoc = db.collection('users').doc(uid);

    for (final sub in userSubcollections) {
      final snap = await userDoc.collection(sub).get();
      if (snap.docs.isEmpty) continue;
      final batch = db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    await userDoc.delete();
  }

  Future<void> _reauthenticateWithGoogle(User user) async {
    final googleUser = await GoogleSignIn.instance.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: googleUser.authentication.idToken,
    );
    await user.reauthenticateWithCredential(credential);
  }
}
