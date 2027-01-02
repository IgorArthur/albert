import 'dart:io';

import 'package:albert/core/error/failures.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:albert/features/onboarding/domain/usecases/save_onboarding_profile.dart';
import 'package:albert/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:albert/features/onboarding/presentation/widgets/basic_profile_gate_view.dart';
import 'package:albert/features/onboarding/presentation/widgets/language_gate_view.dart';
import 'package:albert/features/onboarding/presentation/widgets/manual_disclaimer_view.dart';
import 'package:albert/features/onboarding/presentation/widgets/plan_choice_gate_view.dart';
import 'package:albert/features/profile/domain/models/user_profile.dart';
import 'package:albert/features/profile/domain/repositories/profile_repository.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/widgets/exercise_draft_card.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

class _FakeOnboardingRepo implements OnboardingRepository {
  @override
  Future<Either<Failure, OnboardingProfile?>> getProfile() async =>
      const Right(null);

  @override
  Future<bool> isCompleted() async => false;

  @override
  Future<Either<Failure, void>> saveProfile(OnboardingProfile profile) async =>
      const Right(null);
}

class _FakeProfileRepo implements ProfileRepository {
  UserProfile? stored;

  @override
  Future<UserProfile?> getProfile() async => stored;

  @override
  Future<void> saveProfile(UserProfile profile) async {
    stored = profile;
  }

  @override
  Future<void> clearProfile() async {
    stored = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('albert_gates_widget_test_');
    Hive.init(tempDir.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(RoutineAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(ExerciseAdapter());
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(WorkoutSessionAdapter());
    }
    boxAuth = await Hive.openBox('boxAuth');
    boxRoutines = await Hive.openBox<Routine>('boxRoutines');
    boxWorkoutSessions = await Hive.openBox<WorkoutSession>('boxWorkoutSessions');
    boxActiveSession = await Hive.openBox('boxActiveSession');
    await ExerciseCatalog.ensureLoaded();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
    Get.put<ProfileRepository>(_FakeProfileRepo());
    final profileCtrl = Get.put(ProfileController());
    profileCtrl.language.value = 'en';
    profileCtrl.isMetric.value = true;
  });

  Widget wrap(Widget child, {Locale locale = const Locale('en', 'US')}) {
    return GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: const Locale('en', 'US'),
      home: Scaffold(body: child),
    );
  }

  testWidgets('Language Gate renders EN options and advances to welcome', (tester) async {
    final obCtrl = Get.put(
      OnboardingController(
        saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
      ),
    );
    expect(obCtrl.phase.value, OnboardingPhase.language);

    await tester.pumpWidget(wrap(LanguageGateView(controller: obCtrl)));
    await tester.pumpAndSettle();

    expect(find.text('Português (Brasil)'), findsOneWidget);
    expect(find.text('English (US)'), findsOneWidget);
    expect(find.text('Choose your language'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(obCtrl.phase.value, OnboardingPhase.welcome);
  });

  testWidgets('Language Gate renders PT-BR strings and advances to welcome', (tester) async {
    Get.find<ProfileController>().language.value = 'pt';
    final obCtrl = Get.put(
      OnboardingController(
        saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
      ),
    );
    await tester.pumpWidget(
      wrap(
        LanguageGateView(controller: obCtrl),
        locale: const Locale('pt', 'BR'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Escolha seu idioma'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(obCtrl.phase.value, OnboardingPhase.welcome);
    expect(Get.find<ProfileController>().language.value, 'pt');
  });

  testWidgets('Guest Basic Profile Gate shows all 4 fields and cm/kg <-> in/lb toggle', (tester) async {
    final obCtrl = Get.put(
      OnboardingController(
        saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
      ),
    );

    await tester.pumpWidget(wrap(BasicProfileGateView(controller: obCtrl)));
    await tester.pumpAndSettle();

    expect(find.text('Name'), findsWidgets);
    expect(find.text('Birthdate'), findsOneWidget);
    expect(find.text('Height (optional)'), findsOneWidget);
    expect(find.text('Weight (optional)'), findsOneWidget);
    expect(find.text('cm / kg'), findsOneWidget);
    expect(find.text('in / lb'), findsOneWidget);
    expect(find.text('cm'), findsOneWidget);
    expect(find.text('kg'), findsOneWidget);

    await tester.tap(find.text('in / lb'));
    await tester.pumpAndSettle();

    expect(find.text('in'), findsOneWidget);
    expect(find.text('lb'), findsOneWidget);
  });

  testWidgets('Fresh Google Sign-In prefills name/email, has no fake defaults, and prompts only missing fields', (tester) async {
    final p = ProfileController.to;
    p.displayName.value = 'Maria Silva';
    p.email.value = 'maria@example.com';
    p.dateOfBirth.value = DateTime(1995, 5, 10);
    p.heightCm.value = 0.0; // missing
    p.weightKg.value = 0.0; // missing

    final obCtrl = Get.put(
      OnboardingController(
        saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
      ),
    );

    await tester.pumpWidget(wrap(BasicProfileGateView(controller: obCtrl)));
    await tester.pumpAndSettle();

    // Name & email prefilled; Birthdate already present so hidden; only Height & Weight prompted
    expect(find.text('Maria Silva'), findsOneWidget);
    expect(find.text('maria@example.com'), findsOneWidget);
    expect(find.text('Birthdate'), findsNothing);
    expect(find.text('Height (optional)'), findsOneWidget);
    expect(find.text('Weight (optional)'), findsOneWidget);
    expect(find.text('180'), findsNothing);
    expect(find.text('75'), findsNothing);
  });

  testWidgets('Returning user with complete basic profile skips Basic Profile Gate', (tester) async {
    final p = ProfileController.to;
    p.displayName.value = 'Carlos';
    p.dateOfBirth.value = DateTime(1990, 3, 20);
    p.heightCm.value = 175;
    p.weightKg.value = 72;

    final obCtrl = Get.put(
      OnboardingController(
        saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
      ),
    );
    await tester.pumpAndSettle();

    expect(obCtrl.phase.value, OnboardingPhase.language);
    obCtrl.proceedFromLanguage();
    expect(obCtrl.phase.value, OnboardingPhase.welcome);
    obCtrl.proceedFromWelcome();
    expect(obCtrl.phase.value, OnboardingPhase.planChoice);
  });

  test('BirthdateMaskFormatter auto-inserts slashes and strips non-digits', () {
    final formatter = BirthdateMaskFormatter();
    final res = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '15a08b199512'),
    );
    expect(res.text, '15/08/1995');
    expect(res.selection.baseOffset, 10);

    final partial = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '1508'),
    );
    expect(partial.text, '15/08');
  });

  testWidgets('Custom Plan Choice Gate -> Manual Disclaimer requires checkbox confirmation', (tester) async {
    final obCtrl = Get.put(
      OnboardingController(
        saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
      ),
    );
    obCtrl.phase.value = OnboardingPhase.planChoice;

    await tester.pumpWidget(wrap(PlanChoiceGateView(controller: obCtrl)));
    await tester.pumpAndSettle();

    expect(find.text('Want Albert to build your workout plan?'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
    expect(find.text('Yes, build my plan'), findsOneWidget);
    expect(find.text("No, I'll create my own"), findsOneWidget);

    // Tapping a card selects it without immediately navigating away
    await tester.tap(find.text("No, I'll create my own"));
    await tester.pumpAndSettle();
    expect(obCtrl.selectedPlanChoice.value, 'manual');
    expect(obCtrl.phase.value, OnboardingPhase.planChoice);

    // Tapping the bottom Continue button proceeds to the selected flow
    await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(obCtrl.phase.value, OnboardingPhase.manualDisclaimer);

    await tester.pumpWidget(wrap(ManualDisclaimerView(controller: obCtrl)));
    await tester.pumpAndSettle();

    // Real localized keys render (never raw 'disclaimer_title' / 'disclaimer_body')
    expect(find.text('Health & AI disclaimer'), findsOneWidget);
    expect(find.text('disclaimer_title'), findsNothing);
    expect(find.text('disclaimer_body'), findsNothing);

    final btnFinder = find.widgetWithText(ElevatedButton, 'Confirm and continue');
    expect(tester.widget<ElevatedButton>(btnFinder).onPressed, isNull);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(btnFinder).onPressed, isNotNull);
  });

  testWidgets('ExerciseDraftCard filters by muscleGroup, matches diacritics, and shows custom-exercise notice', (tester) async {
    Get.put(WorkoutsController());
    final exercise = Exercise(name: '', sets: 3, reps: 10, kg: 0);

    await tester.pumpWidget(
      wrap(
        SingleChildScrollView(
          child: ExerciseDraftCard(index: 0, exercise: exercise),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Select Arms muscle group via dropdown
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arms').last);
    await tester.pumpAndSettle();

    // Type diacritic-less query matching Portuguese "Tríceps corda na polia"
    await tester.enterText(find.byType(TextField).first, 'triceps');
    await tester.pumpAndSettle();
    expect(find.text('Cable tricep pushdown'), findsOneWidget);

    // Type a custom exercise name
    await tester.enterText(find.byType(TextField).first, 'Zottman special');
    await tester.pumpAndSettle();

    final customOption = find.textContaining('Zottman special').last;
    await tester.tap(customOption);
    await tester.pumpAndSettle();

    expect(exercise.isCustom, isTrue);
    expect(exercise.catalogId, isNull);
    expect(
      find.text('No demonstration images or videos'),
      findsOneWidget,
    );
    expect(
      find.text(
        "Custom exercises don't have a visual guide. You can switch to a catalog exercise anytime.",
      ),
      findsOneWidget,
    );
  });
}
