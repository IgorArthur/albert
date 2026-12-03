import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/auth_user.dart';

abstract class AuthRepository {
  /// Sign in with Google and return the authenticated user.
  Future<Either<Failure, AuthUser>> signInWithGoogle();

  /// Continue as a guest (anonymous / offline user).
  Either<Failure, AuthUser> continueAsGuest();

  /// Sign out the current user.
  Future<Either<Failure, void>> signOut();

  /// Return the currently signed‑in user, or [AuthUser.empty].
  AuthUser get currentUser;
}
