import 'package:albert/features/coach/presentation/controllers/coach_controller.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_local_datasource.dart';
import 'package:albert/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:albert/features/profile/data/services/account_deletion_service.dart';
import 'package:albert/features/profile/domain/models/user_profile.dart';
import 'package:albert/features/profile/domain/repositories/profile_repository.dart';
import 'package:albert/features/progress/presentation/getx/progress_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/utils.dart';
import 'package:albert/features/workouts/data/models/workout_model.dart';
import 'package:albert/features/workouts/presentation/controllers/workout_controller.dart';
import 'package:albert/features/workouts/presentation/getx/session_controller.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ProfileController extends GetxController {
  static ProfileController get to => Get.find();

  static const double cmPerInch = 2.54;
  static const double lbPerKg = 2.20462;

  // ─── Avatar & Profile ─────────────────────────────────────────────────────

  final List<String> avatarOptions = [
    '💪',
    '🔥',
    '🏋️',
    '🥇',
    '⚡',
    '🧠',
    '🦾',
    '🐺',
    '👽',
  ];

  final RxString selectedAvatar = '💪'.obs;
  final RxString displayName = ''.obs;
  final RxString email = ''.obs;
  final RxString photoUrl = ''.obs;
  final RxBool isEditingProfile = false.obs;

  late final TextEditingController nameController;
  late final TextEditingController emailController;

  // ─── Body Stats (canonical metric storage: cm & kg; 0 = unset) ────────────

  final RxDouble heightCm = 0.0.obs;
  final RxDouble weightKg = 0.0.obs;
  final Rxn<DateTime> dateOfBirth = Rxn<DateTime>();

  bool get hasValidName =>
      displayName.value.trim().isNotEmpty &&
      displayName.value.trim() != 'Athlete';
  bool get hasValidBirthdate => dateOfBirth.value != null;
  bool get hasValidHeight => heightCm.value > 0;
  bool get hasValidWeight => weightKg.value > 0;
  bool get isBasicProfileComplete => hasValidName && hasValidBirthdate;

  late final TextEditingController heightController;
  late final TextEditingController weightController;
  late final TextEditingController birthdayController;

  // ─── Units ────────────────────────────────────────────────────────────────

  final RxBool isMetric = true.obs;

  String get heightUnit => isMetric.value ? 'cm' : 'in';
  String get weightUnit => isMetric.value ? 'kg' : 'lb';
  String get heightLabel =>
      isMetric.value ? 'profile_height_cm'.tr : 'profile_height_in'.tr;
  String get weightLabel =>
      isMetric.value ? 'profile_weight_kg'.tr : 'profile_weight_lb'.tr;
  String get heightHint => isMetric.value ? '180' : '70.9';
  String get weightHint => isMetric.value ? '75' : '165.3';
  String get weightUnitDisplay => isMetric.value ? 'kg' : 'lb';

  static String formatMeasurement(double value) {
    final rounded = (value * 10).round() / 10.0;
    if ((rounded - rounded.roundToDouble()).abs() < 0.05) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1);
  }

  String _formattedHeightForUnit(double cm, {required bool metric}) =>
      cm <= 0 ? '' : formatMeasurement(metric ? cm : (cm / cmPerInch));

  String _formattedWeightForUnit(double kg, {required bool metric}) =>
      kg <= 0 ? '' : formatMeasurement(metric ? kg : (kg * lbPerKg));

  static String formatDateForLanguage(DateTime d, String langCode) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    final year = d.year.toString();
    return langCode == 'pt' ? '$day/$month/$year' : '$month/$day/$year';
  }

  String get formattedBirthday {
    final currentLang = language.value;
    if (dateOfBirth.value == null) return '';
    return formatDateForLanguage(dateOfBirth.value!.toLocal(), currentLang);
  }

  int? get age {
    if (dateOfBirth.value == null) return null;
    final today = DateTime.now();
    final d = dateOfBirth.value!.toLocal();
    int years = today.year - d.year;
    if (today.month < d.month ||
        (today.month == d.month && today.day < d.day)) {
      years--;
    }
    return years;
  }

  final RxString appTheme = 'Dark'.obs;

  ThemeMode get currentThemeMode {
    switch (appTheme.value) {
      case 'Light':
        return ThemeMode.light;
      case 'Dark':
        return ThemeMode.dark;
      case 'System':
      default:
        return ThemeMode.system;
    }
  }

  void setAppTheme(String theme) {
    appTheme.value = theme;
    boxAuth.put('appTheme', theme);
    Get.changeThemeMode(currentThemeMode);
  }

  // ─── Notifications ────────────────────────────────────────────────────────

  final RxBool workoutReminders = true.obs;
  final RxBool streakAlerts = true.obs;
  final RxBool albertTips = false.obs;

  // ─── Font Size ────────────────────────────────────────────────────────────

  final Rx<TextSize> textSize = TextSize.normal.obs;

  void setTextSize(TextSize size) {
    textSize.value = size;
    TextSizeManager.setSize(size);
    boxAuth.put('textSize', size.name);
  }

  // ─── Language ─────────────────────────────────────────────────────────────

  final RxString language = 'pt'.obs;

  Locale get currentLocale => language.value == 'en'
      ? const Locale('en', 'US')
      : const Locale('pt', 'BR');

  void setLanguage(String lang) {
    language.value = lang;
    boxAuth.put('language', lang);
    Get.updateLocale(currentLocale);
    if (dateOfBirth.value != null) {
      birthdayController.text = formattedBirthday;
    }
  }

  // ─── Gamification (read-only) ─────────────────────────────────────────────

  int get level => Get.isRegistered<ProgressController>()
      ? ProgressController.to.level.value
      : 1;

  int get currentXp => Get.isRegistered<ProgressController>()
      ? ProgressController.to.currentXp.value
      : 0;

  int get maxXp => Get.isRegistered<ProgressController>()
      ? (ProgressController.to.xpToNextLevel.value +
          ProgressController.to.currentXp.value)
      : 250;

  int get streakDays => Get.isRegistered<ProgressController>()
      ? ProgressController.to.streakDays.value
      : 0;

  String get emailSubtitle =>
      email.value.isEmpty ? 'profile_no_email'.tr : email.value;

  String get xpLabel =>
      'profile_xp_label'.trParams({'xp': '$currentXp', 'max': '$maxXp'});
  String get streakLabel =>
      'profile_streak_label'.trParams({'days': '$streakDays'});
  String get levelLabel =>
      'profile_level_label'.trParams({'level': '$level'});

  // ─── Lifecycle ────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    _hydratePreferencesFromHive();
    nameController = TextEditingController(text: displayName.value);
    emailController = TextEditingController(text: email.value);
    heightController = TextEditingController(
      text: _formattedHeightForUnit(heightCm.value, metric: isMetric.value),
    );
    weightController = TextEditingController(
      text: _formattedWeightForUnit(weightKg.value, metric: isMetric.value),
    );
    birthdayController = TextEditingController();
    loadUserFromStorage();
  }

  void _hydratePreferencesFromHive() {
    final savedTheme = boxAuth.get('appTheme') as String?;
    if (savedTheme != null && savedTheme.isNotEmpty) {
      appTheme.value = savedTheme;
    }

    final savedMetric = boxAuth.get('isMetric');
    if (savedMetric is bool) {
      isMetric.value = savedMetric;
    }

    final savedSizeName = boxAuth.get('textSize') as String?;
    if (savedSizeName != null) {
      final matched = TextSize.values.firstWhere(
        (e) => e.name == savedSizeName,
        orElse: () => TextSize.normal,
      );
      textSize.value = matched;
      TextSizeManager.setSize(matched);
    }

    final savedLang = boxAuth.get('language') as String?;
    if (savedLang == 'en' || savedLang == 'pt') {
      language.value = savedLang!;
    }
  }

  void loadUserFromStorage() async {
    _hydratePreferencesFromHive();
    final profile = await Get.find<ProfileRepository>().getProfile();
    if (profile != null) {
      displayName.value = profile.displayName;
      email.value = profile.email;
      photoUrl.value = profile.photoUrl;
      selectedAvatar.value = profile.avatar;
      nameController.text = profile.displayName;
      emailController.text = profile.email;
      heightCm.value = profile.heightCm;
      weightKg.value = profile.weightKg;
      heightController.text = _formattedHeightForUnit(
        profile.heightCm,
        metric: isMetric.value,
      );
      weightController.text = _formattedWeightForUnit(
        profile.weightKg,
        metric: isMetric.value,
      );
      dateOfBirth.value = profile.dateOfBirth;
      birthdayController.text = formattedBirthday;
    } else {
      displayName.value = '';
      email.value = '';
      photoUrl.value = '';
      selectedAvatar.value = '💪';
      nameController.text = '';
      emailController.text = '';
      heightCm.value = 0.0;
      weightKg.value = 0.0;
      heightController.text = '';
      weightController.text = '';
      dateOfBirth.value = null;
      birthdayController.text = '';
    }
  }

  /// Persists the Basic Profile Info Gate values to local Hive (and Firestore if signed in).
  Future<void> saveBasicProfile({
    required String name,
    required DateTime birthdate,
    required double heightCmVal,
    required double weightKgVal,
  }) async {
    final trimmedName = name.trim();
    displayName.value = trimmedName;
    nameController.text = trimmedName;
    dateOfBirth.value = birthdate;
    birthdayController.text = formattedBirthday;
    heightCm.value = heightCmVal;
    weightKg.value = weightKgVal;
    heightController.text = _formattedHeightForUnit(
      heightCmVal,
      metric: isMetric.value,
    );
    weightController.text = _formattedWeightForUnit(
      weightKgVal,
      metric: isMetric.value,
    );

    final userMap = boxAuth.get('user');
    final uid = userMap is Map ? (userMap['uid'] as String? ?? '') : '';
    final profile = UserProfile(
      uid: uid,
      email: email.value,
      displayName: trimmedName,
      photoUrl: photoUrl.value,
      avatar: selectedAvatar.value,
      heightCm: heightCmVal,
      weightKg: weightKgVal,
      dateOfBirth: birthdate,
    );
    if (Get.isRegistered<ProfileRepository>()) {
      await Get.find<ProfileRepository>().saveProfile(profile);
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    heightController.dispose();
    weightController.dispose();
    birthdayController.dispose();
    super.onClose();
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  void selectAvatar(String avatar) async {
    selectedAvatar.value = avatar;
    photoUrl.value = '';

    final current = UserProfile(
      uid: email.value.isNotEmpty ? (boxAuth.get('user')?['uid'] ?? '') : '',
      email: email.value,
      displayName: displayName.value,
      photoUrl: '',
      avatar: avatar,
      heightCm: heightCm.value,
      weightKg: weightKg.value,
      dateOfBirth: dateOfBirth.value,
    );
    await Get.find<ProfileRepository>().saveProfile(current);
  }

  void toggleUnit(bool metric) {
    if (isMetric.value == metric) return;

    final rawHeight =
        double.tryParse(heightController.text.trim().replaceAll(',', '.'));
    final rawWeight =
        double.tryParse(weightController.text.trim().replaceAll(',', '.'));

    if (metric) {
      // Converting Imperial (in / lb) -> Metric (cm / kg)
      if (rawHeight != null && rawHeight > 0) {
        heightCm.value = rawHeight * cmPerInch;
      }
      if (rawWeight != null && rawWeight > 0) {
        weightKg.value = rawWeight / lbPerKg;
      }
    } else {
      // Converting Metric (cm / kg) -> Imperial (in / lb)
      if (rawHeight != null && rawHeight > 0) {
        heightCm.value = rawHeight;
      }
      if (rawWeight != null && rawWeight > 0) {
        weightKg.value = rawWeight;
      }
    }

    isMetric.value = metric;
    boxAuth.put('isMetric', metric);

    heightController.text = _formattedHeightForUnit(
      heightCm.value,
      metric: metric,
    );
    weightController.text = _formattedWeightForUnit(
      weightKg.value,
      metric: metric,
    );
  }

  void saveProfile() async {
    displayName.value = nameController.text.trim().isEmpty
        ? 'profile_name_hint'.tr
        : nameController.text.trim();

    final current = UserProfile(
      uid: email.value.isNotEmpty ? (boxAuth.get('user')?['uid'] ?? '') : '',
      email: email.value,
      displayName: displayName.value,
      photoUrl: photoUrl.value,
      avatar: selectedAvatar.value,
      heightCm: heightCm.value,
      weightKg: weightKg.value,
      dateOfBirth: dateOfBirth.value,
    );
    await Get.find<ProfileRepository>().saveProfile(current);

    isEditingProfile.value = false;

    Get.snackbar(
      'profile_saved_title'.tr,
      'profile_saved_body'.tr,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void saveEmail() {
    email.value = emailController.text.trim();
    Get.snackbar(
      'profile_email_saved_title'.tr,
      'profile_email_saved_body'.tr,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void saveBodyInfo() async {
    final parsedHeight =
        double.tryParse(heightController.text.trim().replaceAll(',', '.'));
    final parsedWeight =
        double.tryParse(weightController.text.trim().replaceAll(',', '.'));

    if (parsedHeight != null && parsedHeight > 0) {
      heightCm.value =
          isMetric.value ? parsedHeight : (parsedHeight * cmPerInch);
    }
    if (parsedWeight != null && parsedWeight > 0) {
      weightKg.value =
          isMetric.value ? parsedWeight : (parsedWeight / lbPerKg);
    }

    heightController.text = _formattedHeightForUnit(
      heightCm.value,
      metric: isMetric.value,
    );
    weightController.text = _formattedWeightForUnit(
      weightKg.value,
      metric: isMetric.value,
    );

    final current = UserProfile(
      uid: email.value.isNotEmpty ? (boxAuth.get('user')?['uid'] ?? '') : '',
      email: email.value,
      displayName: displayName.value,
      photoUrl: photoUrl.value,
      avatar: selectedAvatar.value,
      heightCm: heightCm.value,
      weightKg: weightKg.value,
      dateOfBirth: dateOfBirth.value,
    );
    await Get.find<ProfileRepository>().saveProfile(current);

    Get.snackbar(
      'profile_body_saved_title'.tr,
      'profile_body_saved_body'.tr,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> selectBirthday(BuildContext context) async {
    final isDark = AppColors.isDark(context);
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: dateOfBirth.value ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'profile_dob_label'.tr,
      cancelText: 'workouts_cancel'.tr,
      fieldHintText: 'profile_dob_placeholder'.tr,
      fieldLabelText: 'profile_dob_label'.tr,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? const ColorScheme.dark(
                    primary: AppColors.primary100,
                    onPrimary: Colors.white,
                    surface: AppColors.surfaceCard,
                    onSurface: Color(0xFFF5F3F0),
                  )
                : const ColorScheme.light(
                    primary: AppColors.primary100,
                    onPrimary: Colors.white,
                    surface: AppColors.lightCard,
                    onSurface: Color(0xFF171514),
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      dateOfBirth.value = picked;
      birthdayController.text = formattedBirthday;
    }
  }

  void confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('profile_reset_title'.tr)
            .subtitle1(color: AppColors.textPrimary(ctx)),
        content: Text('profile_reset_body'.tr)
            .body2(color: AppColors.textMuted(ctx)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text('profile_reset_cancel'.tr)
                .body2Bold(color: AppColors.textMuted(ctx)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              resetSettings();
            },
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text('profile_reset_confirm'.tr)
                .body2Bold(color: AppColors.error100),
          ),
        ],
      ),
    );
  }

  void resetSettings() async {
    isMetric.value = true;
    workoutReminders.value = true;
    streakAlerts.value = true;
    albertTips.value = false;
    setAppTheme('Dark');
    setTextSize(TextSize.normal);
    setLanguage('pt');

    await boxAuth.put('isMetric', true);

    final user = boxAuth.get('user');
    final isLoggedIn = user != null && user is Map;
    if (!isLoggedIn) {
      await Get.find<ProfileRepository>().clearProfile();
      displayName.value = '';
      email.value = '';
      photoUrl.value = '';
      selectedAvatar.value = '💪';
      nameController.text = '';
      emailController.text = '';
      heightCm.value = 0.0;
      weightKg.value = 0.0;
      heightController.text = '';
      weightController.text = '';
      dateOfBirth.value = null;
      birthdayController.text = '';
    } else {
      heightCm.value = 0.0;
      weightKg.value = 0.0;
      heightController.text = '';
      weightController.text = '';

      final current = UserProfile(
        uid: user['uid'] ?? '',
        email: user['email'] ?? '',
        displayName: user['displayName'] ?? '',
        photoUrl: user['photoURL'] ?? '',
        avatar: selectedAvatar.value,
        heightCm: 0.0,
        weightKg: 0.0,
        dateOfBirth: dateOfBirth.value,
      );
      await Get.find<ProfileRepository>().saveProfile(current);
    }

    Get.snackbar(
      'profile_reset_done_title'.tr,
      'profile_reset_done_body'.tr,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void confirmSignOut(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('profile_sign_out_title'.tr)
            .subtitle1(color: AppColors.textPrimary(ctx)),
        content: Text('profile_sign_out_body'.tr)
            .body2(color: AppColors.textMuted(ctx)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text('profile_reset_cancel'.tr)
                .body2Bold(color: AppColors.textMuted(ctx)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              signOut(context);
            },
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text('profile_sign_out_confirm'.tr)
                .body2Bold(color: AppColors.error100),
          ),
        ],
      ),
    );
  }

  bool get isGoogleSignedIn {
    try {
      return FirebaseAuth.instance.currentUser != null;
    } catch (_) {
      return false;
    }
  }

  Future<void> _clearAllLocalUserState() async {
    await Get.find<ProfileRepository>().clearProfile();
    await boxRoutines.clear();
    await boxWorkoutSessions.clear();
    await boxActiveSession.clear();
    await OnboardingLocalDataSourceImpl().clear();
    if (Hive.isBoxOpen('workoutCacheBox')) {
      await Hive.box<WorkoutModel>('workoutCacheBox').clear();
    }
    if (Hive.isBoxOpen('coachChatBox')) {
      await Hive.box('coachChatBox').clear();
    }
    if (Hive.isBoxOpen('coachUsageBox')) {
      await Hive.box('coachUsageBox').clear();
    }

    displayName.value = '';
    email.value = '';
    photoUrl.value = '';
    selectedAvatar.value = '💪';
    nameController.text = '';
    emailController.text = '';
    heightCm.value = 0.0;
    weightKg.value = 0.0;
    heightController.text = '';
    weightController.text = '';
    dateOfBirth.value = null;
    birthdayController.text = '';

    if (Get.isRegistered<OnboardingController>()) {
      Get.delete<OnboardingController>(force: true);
    }
    if (Get.isRegistered<SessionController>()) {
      SessionController.to.activeSession.value = null;
      SessionController.to.pendingSession.value = null;
    }
    if (Get.isRegistered<WorkoutsController>()) {
      WorkoutsController.to.reloadLocalOnly();
    }
    if (Get.isRegistered<WorkoutController>()) {
      Get.find<WorkoutController>().loadWorkouts();
    }
    if (Get.isRegistered<ProgressController>()) {
      await ProgressController.to.reloadFromLocalOnly();
    }
    if (Get.isRegistered<CoachController>()) {
      Get.find<CoachController>().messages.clear();
    }
  }

  void signOut(BuildContext context) async {
    showLoadingOverlay(context, 'logout_loading'.tr);
    try {
      await FirebaseAuth.instance.signOut();
      await GoogleSignIn.instance.signOut();
      await _clearAllLocalUserState();
    } catch (e) {
      debugPrint('Error during sign out: $e');
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
    router.go(Routes.loginPage);
  }

  void confirmDeleteAccount(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'profile_delete_account_title'.tr,
          textAlign: TextAlign.center,
        ).subtitle1(color: AppColors.textPrimary(ctx)),
        content: Text(
          'profile_delete_account_body'.tr,
          textAlign: TextAlign.center,
        ).body2(color: AppColors.textMuted(ctx)),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text('profile_reset_cancel'.tr)
                .body2Bold(color: AppColors.textMuted(ctx)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              deleteAccount(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error100,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text('profile_delete_account_confirm'.tr)
                .body2Bold(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Future<void> deleteAccount(BuildContext context) async {
    showLoadingOverlay(context, 'profile_delete_account_loading'.tr);
    var deleted = false;
    try {
      await AccountDeletionService().deleteCurrentAccountAndData();
      await _clearAllLocalUserState();
      deleted = true;
    } catch (e) {
      debugPrint('Error deleting account: $e');
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    if (deleted) {
      router.go(Routes.loginPage);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'profile_delete_account_error'.tr,
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error100,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
