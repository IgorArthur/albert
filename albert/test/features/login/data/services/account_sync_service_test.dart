import 'package:albert/features/login/data/services/account_sync_service.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:flutter_test/flutter_test.dart';

LocalAccountSnapshot _local({String? uid, int routines = 0, int sessions = 0}) =>
    LocalAccountSnapshot(
      previousUid: uid,
      existingProfile: null,
      routines: List.generate(
        routines,
        (i) => Routine(
          id: '$i',
          name: 'R$i',
          icon: '🔥',
          createdAt: DateTime(2026),
          exercises: const [],
        ),
      ),
      sessions: const [],
      onboardingProfile: null,
      onboardingStep: 0,
    );

void main() {
  group('resolveSyncDecision', () {
    test('both local and cloud -> prompt conflict', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: true, hasCloudData: true),
        SyncDecision.promptConflict,
      );
    });
    test('only cloud -> pull cloud to local', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: false, hasCloudData: true),
        SyncDecision.pullCloudToLocal,
      );
    });
    test('only local -> push local to cloud', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: true, hasCloudData: false),
        SyncDecision.pushLocalToCloud,
      );
    });
    test('neither -> fresh account', () {
      expect(
        AccountSyncService.resolveSyncDecision(
            hasLocalData: false, hasCloudData: false),
        SyncDecision.freshAccount,
      );
    });
  });

  group('cloud with onboarding only (0 workouts)', () {
    test('local guest data + cloud onboarding only -> push local, no prompt', () {
      expect(
        AccountSyncService.resolveSyncDecision(
          hasLocalData: true,
          hasCloudData: false,
          hasCloudOnboarding: true,
        ),
        SyncDecision.pushLocalToCloud,
      );
    });
    test('no local data + cloud onboarding only -> restore from cloud', () {
      expect(
        AccountSyncService.resolveSyncDecision(
          hasLocalData: false,
          hasCloudData: false,
          hasCloudOnboarding: true,
        ),
        SyncDecision.pullCloudToLocal,
      );
    });
  });

  group('hasMeaningfulCloudData', () {
    test('no workouts and no sessions is not meaningful', () {
      expect(
        AccountSyncService.hasMeaningfulCloudData(
            cloudRoutinesCount: 0, cloudSessionsCount: 0),
        isFalse,
      );
    });
    test('routines make it meaningful', () {
      expect(
        AccountSyncService.hasMeaningfulCloudData(
            cloudRoutinesCount: 2, cloudSessionsCount: 0),
        isTrue,
      );
    });
    test('sessions make it meaningful', () {
      expect(
        AccountSyncService.hasMeaningfulCloudData(
            cloudRoutinesCount: 0, cloudSessionsCount: 1),
        isTrue,
      );
    });
    test('onboarded flag alone is onboarding data, not conflicting data', () {
      expect(
        AccountSyncService.hasCloudOnboardingData(
            userData: {'onboarded': true}, hasOnboardingProfileDoc: false),
        isTrue,
      );
    });
  });

  group('resolveCloudOnboarded', () {
    test('explicit false is respected', () {
      expect(
        AccountSyncService.resolveCloudOnboarded(
          userData: {'onboarded': false},
          onboardingProfile: null,
          cloudRoutinesCount: 3,
          cloudSessionsCount: 0,
        ),
        isFalse,
      );
    });
    test('missing flag is healed when routines exist', () {
      expect(
        AccountSyncService.resolveCloudOnboarded(
          userData: {'uid': 'x'},
          onboardingProfile: null,
          cloudRoutinesCount: 1,
          cloudSessionsCount: 0,
        ),
        isTrue,
      );
    });
    test('missing flag uses completed onboarding profile', () {
      const profile = OnboardingProfile(
        goal: 'Strength',
        experienceLevel: 'Beginner',
        daysPerWeek: 3,
        sessionMinutes: 45,
        place: 'Full Gym',
        limitations: [],
        limitationNote: '',
        completed: true,
      );
      expect(
        AccountSyncService.resolveCloudOnboarded(
          userData: null,
          onboardingProfile: profile,
          cloudRoutinesCount: 0,
          cloudSessionsCount: 0,
        ),
        isTrue,
      );
    });
  });

  group('LocalAccountSnapshot.hasGuestDataForUser', () {
    test('guest routines count as local data', () {
      expect(_local(routines: 2).hasGuestDataForUser('u1'), isTrue);
    });
    test('no routines or sessions -> no local data', () {
      expect(_local().hasGuestDataForUser('u1'), isFalse);
    });
    test('data owned by the same signed-in user is not guest data', () {
      expect(_local(uid: 'u1', routines: 2).hasGuestDataForUser('u1'), isFalse);
    });
    test('data owned by another account counts as local data', () {
      expect(_local(uid: 'u2', routines: 2).hasGuestDataForUser('u1'), isTrue);
    });
  });
}
