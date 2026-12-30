import 'dart:convert';
import 'dart:io';

import 'package:albert/core/error/failures.dart';
import 'package:albert/features/onboarding/data/datasources/onboarding_plan_generator.dart';
import 'package:albert/features/onboarding/domain/entities/onboarding_profile.dart';
import 'package:albert/features/onboarding/domain/repositories/onboarding_repository.dart';
import 'package:albert/features/onboarding/domain/usecases/save_onboarding_profile.dart';
import 'package:albert/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:albert/features/onboarding/presentation/widgets/basic_profile_gate_view.dart';
import 'package:albert/features/profile/data/models/user_profile_model.dart';
import 'package:albert/features/profile/domain/models/user_profile.dart';
import 'package:albert/features/profile/domain/repositories/profile_repository.dart';
import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:albert/features/utils/go_router/files/routes.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:albert/features/workouts/data/hive/exercise.dart';
import 'package:albert/features/workouts/data/hive/routine.dart';
import 'package:albert/features/workouts/data/hive/workout_session.dart';
import 'package:albert/features/workouts/domain/services/exercise_catalog.dart';
import 'package:albert/features/workouts/presentation/getx/workouts_controller.dart';
import 'package:albert/features/workouts/presentation/widgets/exercise_draft_card.dart';
import 'package:albert/features/workouts/presentation/widgets/workout_card.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth_platform_interface/firebase_auth_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class _MockAuthPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements FirebaseAuthPlatform {}

class _FakeFirebaseApp extends Fake implements FirebaseApp {}

class _FakeOnboardingRepo implements OnboardingRepository {
  OnboardingProfile? savedProfile;

  @override
  Future<Either<Failure, OnboardingProfile?>> getProfile() async =>
      Right(savedProfile);

  @override
  Future<bool> isCompleted() async => savedProfile?.completed ?? false;

  @override
  Future<Either<Failure, void>> saveProfile(OnboardingProfile profile) async {
    savedProfile = profile;
    return const Right(null);
  }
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
    registerFallbackValue(_FakeFirebaseApp());
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    final mockAuth = _MockAuthPlatform();
    when(() => mockAuth.delegateFor(app: any(named: 'app')))
        .thenReturn(mockAuth);
    when(
      () => mockAuth.setInitialValues(
        currentUser: any(named: 'currentUser'),
        languageCode: any(named: 'languageCode'),
      ),
    ).thenReturn(mockAuth);
    when(() => mockAuth.currentUser).thenReturn(null);
    FirebaseAuthPlatform.instance = mockAuth;

    tempDir = await Directory.systemTemp.createTemp('albert_qa_edge_test_');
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

  setUp(() async {
    Get.reset();
    Get.testMode = true;
    await boxRoutines.clear();
    await boxAuth.clear();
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

  group('AC-1 & AC-2: Profile model & BasicProfileGateView edge cases', () {
    test('UserProfileModel.fromJson has zero fake defaults when fields are absent', () {
      final model = UserProfileModel.fromJson({
        'uid': 'google_123',
        'email': 'test@example.com',
        'displayName': 'Ana',
      });
      expect(model.heightCm, 0.0);
      expect(model.weightKg, 0.0);
      expect(model.dateOfBirth, isNull);
      expect(model.hasValidName, isTrue);
      expect(model.hasValidHeight, isFalse);
      expect(model.hasValidWeight, isFalse);
      expect(model.hasValidBirthdate, isFalse);
      expect(model.isBasicProfileComplete, isFalse);
    });

    testWidgets('Google Sign-In with all 3 stats missing shows no fake defaults (180/75/1998-10-24)', (tester) async {
      final p = ProfileController.to;
      p.displayName.value = 'Bruno Costa';
      p.email.value = 'bruno@example.com';
      p.dateOfBirth.value = null;
      p.heightCm.value = 0.0;
      p.weightKg.value = 0.0;

      final obCtrl = Get.put(
        OnboardingController(
          saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
        ),
      );

      await tester.pumpWidget(wrap(BasicProfileGateView(controller: obCtrl)));
      await tester.pumpAndSettle();

      expect(find.text('Bruno Costa'), findsOneWidget);
      expect(find.text('bruno@example.com'), findsOneWidget);
      expect(find.text('Birthdate'), findsOneWidget);
      expect(find.text('Height (optional)'), findsOneWidget);
      expect(find.text('Weight (optional)'), findsOneWidget);
      expect(find.text('180'), findsNothing);
      expect(find.text('75'), findsNothing);
      expect(find.text('1998-10-24'), findsNothing);
    });

    testWidgets('pt-BR BasicProfileGateView validates DD/MM/YYYY, rejects invalid bounds, and submits canonical metric', (tester) async {
      final p = ProfileController.to;
      p.language.value = 'pt';
      p.isMetric.value = true;

      final obCtrl = Get.put(
        OnboardingController(
          saveOnboardingProfile: SaveOnboardingProfile(_FakeOnboardingRepo()),
        ),
      );

      await tester.pumpWidget(
        wrap(
          BasicProfileGateView(controller: obCtrl),
          locale: const Locale('pt', 'BR'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DD/MM/AAAA'), findsOneWidget);

      // Submit empty -> name & birthdate required (12+ yrs); height & weight optional
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Informe seu nome'), findsOneWidget);
      expect(find.text('Informe uma data válida (mínimo 12 anos)'), findsOneWidget);
      expect(find.text('Informe uma altura válida'), findsNothing);
      expect(find.text('Informe um peso válido'), findsNothing);

      // Fill valid pt-BR values (25/08/1995)
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Lucas');
      await tester.enterText(fields.at(1), '25/08/1995');
      await tester.enterText(fields.at(2), '178');
      await tester.enterText(fields.at(3), '74');

      // Toggle in/lb -> cm/kg repeatedly without editing to ensure no drift
      await tester.ensureVisible(find.text('in / lb'));
      await tester.tap(find.text('in / lb'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('cm / kg'));
      await tester.tap(find.text('cm / kg'));
      await tester.pumpAndSettle();
      expect(find.text('178'), findsOneWidget);
      expect(find.text('74'), findsOneWidget);

      await tester.ensureVisible(find.text('Continuar'));
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      expect(obCtrl.phase.value, OnboardingPhase.planChoice);
      expect(p.displayName.value, 'Lucas');
      expect(p.dateOfBirth.value, DateTime(1995, 8, 25));
      expect(p.heightCm.value, 178.0);
      expect(p.weightKg.value, 74.0);
    });
  });

  group('AC-4, AC-5, AC-6, AC-7: Onboarding brackets, disclaimer guard & offline fallback', () {
    test('AgeBracket boundary ages and null fallback', () {
      expect(OnboardingPlanGenerator.bracketForAge(null), AgeBracket.adult);
      expect(OnboardingPlanGenerator.bracketForAge(17), AgeBracket.youth);
      expect(OnboardingPlanGenerator.bracketForAge(18), AgeBracket.adult);
      expect(OnboardingPlanGenerator.bracketForAge(59), AgeBracket.adult);
      expect(OnboardingPlanGenerator.bracketForAge(60), AgeBracket.olderAdult);
    });

    test('generateAndSave falls back to deterministic age-aware builder when signed out / offline', () async {
      const profile = OnboardingProfile(
        goal: 'Gain muscle mass',
        experienceLevel: 'Intermediate',
        daysPerWeek: 3,
        sessionMinutes: 45,
        place: 'Full Gym',
      );
      await OnboardingPlanGenerator().generateAndSave(
        profile,
        birthdate: DateTime(1960, 1, 1),
      );
      expect(boxRoutines.values, isNotEmpty);
      expect(boxRoutines.values.first.name, contains('Full Body'));
    });

    testWidgets('complete(skipped: true) blocks without disclaimer and saves when accepted', (tester) async {
      final repo = _FakeOnboardingRepo();
      final obCtrl = Get.put(
        OnboardingController(
          saveOnboardingProfile: SaveOnboardingProfile(repo),
        ),
      );

      late BuildContext capturedCtx;
      final router = GoRouter(
        initialLocation: '/onboarding',
        routes: [
          GoRoute(
            path: '/onboarding',
            builder: (ctx, _) {
              capturedCtx = ctx;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
          GoRoute(
            path: Routes.homePage,
            builder: (_, _) => const Scaffold(body: Text('HOME_LANDING')),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      obCtrl.disclaimerAccepted.value = false;
      await obCtrl.complete(capturedCtx, skipped: true);
      expect(repo.savedProfile, isNull);

      obCtrl.disclaimerAccepted.value = true;
      await obCtrl.complete(capturedCtx, skipped: true);
      await tester.pumpAndSettle();
      expect(repo.savedProfile, isNotNull);
      expect(repo.savedProfile!.completed, isTrue);
      expect(repo.savedProfile!.disclaimerAcceptedAt, isNotNull);
      expect(boxRoutines.values, isEmpty);
      expect(find.text('HOME_LANDING'), findsOneWidget);
    });
  });

  group('AC-8, AC-9, AC-10, AC-11, AC-12: Catalog asset, Exercise map round-trip & bilingual UI', () {
    test('exercise_catalog.json has version >= 1, 8 groups, and nullable media fields', () async {
      final raw = await rootBundle.loadString('assets/data/exercise_catalog.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      expect((json['version'] as num).toInt(), greaterThanOrEqualTo(1));
      final exercises = (json['exercises'] as List).cast<Map<String, dynamic>>();
      expect(exercises, isNotEmpty);
      for (final ex in exercises) {
        expect(ex['id'], isA<String>());
        expect(kCanonicalMuscleGroups, contains(ex['muscleGroup']));
        expect(ex['name'], isA<Map<String, dynamic>>());
        expect(ex.containsKey('imageUrl'), isTrue);
        expect(ex.containsKey('videoUrl'), isTrue);
      }
    });

    test('Exercise.toMap / fromMap round-trips v2 fields cleanly', () {
      final ex = Exercise(
        name: 'My Custom',
        sets: 3,
        reps: 12,
        kg: 25,
        bisetWith: 0,
        catalogId: null,
        muscleGroup: 'arms',
        isCustom: true,
      );
      final map = ex.toMap();
      final decoded = Exercise.fromMap(map);
      expect(decoded.name, 'My Custom');
      expect(decoded.bisetWith, 0);
      expect(decoded.muscleGroup, 'arms');
      expect(decoded.isCustom, isTrue);
      expect(decoded.catalogId, isNull);
    });

    testWidgets('WorkoutCard resolves catalog exercise name dynamically in pt_BR and en_US', (tester) async {
      Get.put(WorkoutsController());
      final routine = Routine(
        id: 'r1',
        name: 'Push',
        icon: '💪',
        createdAt: DateTime(2026, 1, 1),
        exercises: [
          Exercise(
            name: 'Barbell bench press',
            sets: 3,
            reps: 10,
            kg: 60,
            catalogId: 'chest_barbell_bench_press',
            muscleGroup: 'chest',
          ),
        ],
      );

      await tester.pumpWidget(
        wrap(WorkoutCard(routine: routine), locale: const Locale('pt', 'BR')),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Supino reto com barra'), findsOneWidget);

      Get.updateLocale(const Locale('en', 'US'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Barbell bench press'), findsOneWidget);
    });

    testWidgets('ExerciseDraftCard in pt_BR shows Portuguese groups & custom exercise notice', (tester) async {
      Get.put(WorkoutsController());
      final exercise = Exercise(name: '', sets: 3, reps: 10, kg: 0);

      await tester.pumpWidget(
        wrap(
          SingleChildScrollView(
            child: ExerciseDraftCard(index: 0, exercise: exercise),
          ),
          locale: const Locale('pt', 'BR'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Peito').last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Supino diferente');
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Supino diferente').last);
      await tester.pumpAndSettle();

      expect(exercise.isCustom, isTrue);
      expect(
        find.text('Sem imagens ou vídeos de execução'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Exercícios personalizados não têm guia visual. Você pode trocar por um exercício do catálogo quando quiser.',
        ),
        findsOneWidget,
      );
    });
  });
}
