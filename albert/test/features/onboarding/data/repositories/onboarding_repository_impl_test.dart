import 'package:albert/core/usecases/usecase.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_local_datasource.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_remote_datasource.dart';
import 'package:albert/features/onboarding/data/repositories/onboarding_repository_impl.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/onboarding/domain/usecases/save_onboarding_profile.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLocal extends Mock implements OnboardingLocalDataSource {}

class MockRemote extends Mock implements OnboardingRemoteDataSource {}

void main() {
  late OnboardingRepositoryImpl repo;
  late MockLocal mockLocal;
  late MockRemote mockRemote;
  late SaveOnboardingProfile saveUseCase;

  const tProfile = OnboardingProfile(
    goal: 'Sport preparation',
    sport: 'Running',
    experienceLevel: 'Intermediate',
    daysPerWeek: 4,
    sessionMinutes: 45,
    place: 'Full Gym',
    limitations: ['Knee'],
    completed: true,
  );

  setUpAll(() {
    registerFallbackValue(tProfile);
  });

  setUp(() {
    mockLocal = MockLocal();
    mockRemote = MockRemote();
    repo = OnboardingRepositoryImpl(
      localDataSource: mockLocal,
      remoteDataSource: mockRemote,
    );
    saveUseCase = SaveOnboardingProfile(repo);
  });

  test('SaveOnboardingProfile caches locally and saves remotely', () async {
    when(() => mockLocal.cacheProfile(any())).thenAnswer((_) async {});
    when(() => mockRemote.saveProfile(any())).thenAnswer((_) async {});

    final res = await saveUseCase(tProfile);

    expect(res, const Right(null));
    verify(() => mockLocal.cacheProfile(tProfile)).called(1);
    verify(() => mockRemote.saveProfile(tProfile)).called(1);
  });

  test('isCompleted checks remote fetchUserOnboarding and caches state', () async {
    when(() => mockRemote.fetchUserOnboarding()).thenAnswer(
      (_) async => (onboarded: true, step: 4, state: tProfile),
    );
    when(() => mockLocal.cacheProfile(any())).thenAnswer((_) async {});

    expect(await repo.isCompleted(), isTrue);
    verify(() => mockLocal.cacheProfile(tProfile)).called(1);
  });

  test('isCompleted falls back to local when remote throws', () async {
    when(() => mockRemote.fetchUserOnboarding()).thenThrow(Exception('offline'));
    when(() => mockLocal.isCompleted()).thenAnswer((_) async => true);

    expect(await repo.isCompleted(), isTrue);
    verify(() => mockLocal.isCompleted()).called(1);
  });

  test('OnboardingProfile round-trips disclaimerAcceptedAt timestamp', () {
    final ts = DateTime.utc(2026, 12, 19, 14, 30);
    final profile = OnboardingProfile(
      goal: 'Strength',
      experienceLevel: 'Beginner',
      daysPerWeek: 3,
      sessionMinutes: 45,
      place: 'Full Gym',
      completed: true,
      disclaimerAcceptedAt: ts,
    );
    final restored = OnboardingProfile.fromJson(profile.toJson());
    expect(restored.disclaimerAcceptedAt, ts);
    expect(restored, profile);
  });
}
