import '../../../../core/error/exceptions.dart';
import '../../domain/entities/auth_user.dart';

/// Abstracts the Firebase Auth + Google Sign‑In calls so the repository
/// layer stays framework‑agnostic.
abstract class AuthRemoteDataSource {
  Future<AuthUser> signInWithGoogle();
  Future<void> signOut();
  AuthUser get currentUser;
}
