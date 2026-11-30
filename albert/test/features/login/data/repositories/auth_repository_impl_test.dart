import 'package:albert/core/error/exceptions.dart';
import 'package:albert/core/error/failures.dart';
import 'package:albert/core/usecases/usecase.dart';
import 'package:albert/features/login/data/datasources/auth_remote_datasource.dart';
import 'package:albert/features/login/data/repositories/auth_repository_impl.dart';
import 'package:albert/features/login/domain/entities/auth_user.dart';
import 'package:albert/features/login/domain/usecases/sign_in_with_google.dart';
import 'package:albert/features/login/domain/usecases/sign_out.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

void main() {
  late AuthRepositoryImpl repository;
  late MockAuthRemoteDataSource mockRemote;
  late SignInWithGoogle signInWithGoogle;
  late SignOut signOut;

  setUp(() {
    mockRemote = MockAuthRemoteDataSource();
    repository = AuthRepositoryImpl(remoteDataSource: mockRemote);
    signInWithGoogle = SignInWithGoogle(repository);
    signOut = SignOut(repository);
  });

  const tUser = AuthUser(
    uid: 'uid-123',
    email: 'athlete@example.com',
    displayName: 'Athlete',
    photoUrl: 'https://example.com/photo.png',
  );

  group('SignInWithGoogle', () {
    test('should return AuthUser when remote sign-in succeeds', () async {
      when(() => mockRemote.signInWithGoogle()).thenAnswer((_) async => tUser);

      final result = await signInWithGoogle(NoParams());

      verify(() => mockRemote.signInWithGoogle()).called(1);
      expect(result, equals(const Right(tUser)));
    });

    test('should return ServerFailure when remote sign-in throws ServerException', () async {
      when(() => mockRemote.signInWithGoogle())
          .thenThrow(ServerException('auth failed'));

      final result = await signInWithGoogle(NoParams());

      expect(result, equals(const Left(ServerFailure('auth failed'))));
    });
  });

  group('SignOut', () {
    test('should return Right(null) when signOut succeeds', () async {
      when(() => mockRemote.signOut()).thenAnswer((_) async {});

      final result = await signOut(NoParams());

      verify(() => mockRemote.signOut()).called(1);
      expect(result, equals(const Right(null)));
    });

    test('should return ServerFailure when signOut throws ServerException', () async {
      when(() => mockRemote.signOut()).thenThrow(ServerException('signout failed'));

      final result = await signOut(NoParams());

      expect(result, equals(const Left(ServerFailure('signout failed'))));
    });
  });

  group('continueAsGuest & currentUser', () {
    test('continueAsGuest returns AuthUser.empty', () {
      expect(repository.continueAsGuest(), equals(const Right(AuthUser.empty)));
    });

    test('currentUser delegates to remoteDataSource.currentUser', () {
      when(() => mockRemote.currentUser).thenReturn(tUser);
      expect(repository.currentUser, equals(tUser));
    });
  });
}
