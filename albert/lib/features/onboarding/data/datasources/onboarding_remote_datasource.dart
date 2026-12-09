import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/onboarding_profile.dart';

abstract class OnboardingRemoteDataSource {
  Future<OnboardingProfile?> fetchProfile();
  Future<void> saveProfile(OnboardingProfile profile);
  Future<({bool onboarded, int step, OnboardingProfile? state})> fetchUserOnboarding();
  Future<void> saveStepState(int step, OnboardingProfile partial);
}

class OnboardingRemoteDataSourceImpl implements OnboardingRemoteDataSource {
  OnboardingRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore,
        _auth = auth;

  final FirebaseFirestore? _firestore;
  final FirebaseAuth? _auth;

  DocumentReference<Map<String, dynamic>>? get _userDoc {
    final uid = (_auth ?? FirebaseAuth.instance).currentUser?.uid;
    if (uid == null) return null;
    return (_firestore ?? FirebaseFirestore.instance)
        .collection('users')
        .doc(uid);
  }

  DocumentReference<Map<String, dynamic>>? get _doc =>
      _userDoc?.collection('onboarding').doc('profile');

  @override
  Future<OnboardingProfile?> fetchProfile() async {
    final doc = _doc;
    if (doc == null) return null;
    final snap = await doc.get();
    if (!snap.exists || snap.data() == null) return null;
    return OnboardingProfile.fromJson(snap.data()!);
  }

  @override
  Future<void> saveProfile(OnboardingProfile profile) async {
    final doc = _doc;
    if (doc != null) {
      await doc.set({
        ...profile.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
    final userDoc = _userDoc;
    if (userDoc != null) {
      await userDoc.set({
        'onboarded': profile.completed,
        'onboarding_state': {
          'currentStep': 3,
          ...profile.toJson(),
        },
      }, SetOptions(merge: true));
    }
  }

  @override
  Future<({bool onboarded, int step, OnboardingProfile? state})>
      fetchUserOnboarding() async {
    final userDoc = _userDoc;
    if (userDoc == null) {
      return (onboarded: false, step: 0, state: null);
    }
    final snap = await userDoc.get();
    final data = snap.data();
    if (data == null) {
      return (onboarded: false, step: 0, state: null);
    }
    final onboarded = data['onboarded'] as bool? ?? false;
    final rawState = data['onboarding_state'];
    if (rawState is Map) {
      final stateMap = Map<String, dynamic>.from(rawState);
      final step = (stateMap['currentStep'] as num?)?.toInt() ?? 0;
      return (
        onboarded: onboarded,
        step: step,
        state: OnboardingProfile.fromJson(stateMap),
      );
    }
    return (onboarded: onboarded, step: 0, state: null);
  }

  @override
  Future<void> saveStepState(int step, OnboardingProfile partial) async {
    final userDoc = _userDoc;
    if (userDoc == null) return;
    await userDoc.set({
      'onboarded': false,
      'onboarding_state': {
        'currentStep': step,
        ...partial.toJson(),
      },
    }, SetOptions(merge: true));
  }
}
