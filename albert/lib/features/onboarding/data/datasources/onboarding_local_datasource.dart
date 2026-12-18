import 'package:hive_flutter/hive_flutter.dart';
import '../../domain/entities/onboarding_profile.dart';

abstract class OnboardingLocalDataSource {
  Future<OnboardingProfile?> getCachedProfile();
  Future<void> cacheProfile(OnboardingProfile profile);
  Future<bool> isCompleted();
  Future<int> getSavedStep();
  Future<void> saveStepState(int step, OnboardingProfile partial);
  Future<void> clear();
}

class OnboardingLocalDataSourceImpl implements OnboardingLocalDataSource {
  static const _boxName = 'onboardingBox';
  static const _key = 'profile';
  static const _stepKey = 'onboarding_step';

  Future<Box> _openBox() async =>
      Hive.isBoxOpen(_boxName) ? Hive.box(_boxName) : await Hive.openBox(_boxName);

  @override
  Future<OnboardingProfile?> getCachedProfile() async {
    final box = await _openBox();
    final raw = box.get(_key);
    if (raw is! Map) return null;
    return OnboardingProfile.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> cacheProfile(OnboardingProfile profile) async {
    final box = await _openBox();
    await box.put(_key, profile.toJson());
  }

  @override
  Future<bool> isCompleted() async {
    final profile = await getCachedProfile();
    return profile?.completed ?? false;
  }

  @override
  Future<int> getSavedStep() async {
    final box = await _openBox();
    return (box.get(_stepKey) as num?)?.toInt() ?? 0;
  }

  @override
  Future<void> saveStepState(int step, OnboardingProfile partial) async {
    final box = await _openBox();
    await box.put(_stepKey, step);
    await box.put(_key, partial.toJson());
  }

  @override
  Future<void> clear() async {
    final box = await _openBox();
    await box.clear();
  }
}
