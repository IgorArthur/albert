import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../../core/error/exceptions.dart';
import '../../domain/entities/auth_user.dart';
import 'auth_remote_datasource.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseAuth? _injectedAuth;
  AuthRemoteDataSourceImpl([this._injectedAuth]);

  FirebaseAuth get _auth => _injectedAuth ?? FirebaseAuth.instance;

  @override
  Future<AuthUser> signInWithGoogle() async {
    try {
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) throw ServerException('Google sign‑in returned null user');

      return AuthUser(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? 'Athlete',
        photoUrl: user.photoURL ?? '',
      );
    } catch (e) {
      throw ServerException('Google sign‑in failed: $e');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (e) {
      throw ServerException('Sign‑out failed: $e');
    }
  }

  @override
  AuthUser get currentUser {
    final user = _auth.currentUser;
    if (user == null) return AuthUser.empty;
    return AuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? '',
      photoUrl: user.photoURL ?? '',
    );
  }
}
