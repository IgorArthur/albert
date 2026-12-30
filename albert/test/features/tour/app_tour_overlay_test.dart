import 'dart:io';

import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/hive/files/boxes.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';

ThemeData _buildLightTheme() => ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      canvasColor: AppColors.lightBackground,
      cardColor: AppColors.lightCard,
      dividerColor: Colors.black.withValues(alpha: 0.08),
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary100,
        onPrimary: Colors.white,
        surface: AppColors.lightCard,
        onSurface: Color(0xFF171514),
        error: AppColors.error100,
      ),
    );

ThemeData _buildDarkTheme() => ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      cardColor: AppColors.surfaceCard,
      dividerColor: Colors.white.withValues(alpha: 0.08),
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary100,
        onPrimary: Colors.white,
        surface: AppColors.surfaceCard,
        onSurface: Color(0xFFF5F3F0),
        error: AppColors.error100,
      ),
    );

Widget _buildTourHarness({
  required AppTourController controller,
  ThemeMode themeMode = ThemeMode.dark,
  Locale locale = const Locale('en', 'US'),
  double textScale = 1.0,
}) {
  return GetMaterialApp(
    translations: AppTranslations(),
    locale: locale,
    fallbackLocale: const Locale('en', 'US'),
    theme: _buildLightTheme(),
    darkTheme: _buildDarkTheme(),
    themeMode: themeMode,
    builder: (context, child) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      );
    },
    home: Builder(
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  key: controller.startWorkoutKey,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.primary100,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Center(child: Text('Start Workout')),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => controller.start(context),
                  child: const Text('Launch Tour'),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                const Icon(Icons.home_rounded),
                Icon(Icons.fitness_center, key: controller.navWorkoutsKey),
                Icon(Icons.auto_awesome, key: controller.navCoachKey),
                Icon(Icons.bar_chart, key: controller.navProgressKey),
                Icon(Icons.person, key: controller.navProfileKey),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('albert_tour_overlay_test_');
    Hive.init(tempDir.path);
    boxAuth = await Hive.openBox('boxAuth');
  });

  tearDownAll(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() {
    Get.reset();
    Get.testMode = true;
    TextSizeManager.setSize(TextSize.normal);
  });

  tearDown(() async {
    TextSizeManager.setSize(TextSize.normal);
    Get.reset();
  });

  testWidgets('advances through all 5 stops and persists completion on Got it', (
    tester,
  ) async {
    await tester.runAsync(() => boxAuth.clear());
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = Get.put(AppTourController());
    controller.scheduleAfterOnboarding();

    await tester.pumpWidget(_buildTourHarness(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Launch Tour'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 5'), findsOneWidget);
    expect(find.text('Start your workout'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Back'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 5'), findsOneWidget);
    expect(find.text('Your routines'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 5'), findsOneWidget);
    expect(find.text('Coach Albert'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5'), findsOneWidget);
    expect(find.text('Your progress'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('5 / 5'), findsOneWidget);
    expect(find.text('Profile & settings'), findsOneWidget);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Got it'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    expect(find.text('5 / 5'), findsNothing);
    expect(controller.isActive.value, isFalse);
    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isPendingAfterOnboarding, isFalse);
  });

  testWidgets('Skip dismisses early and persists completion', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = Get.put(AppTourController());
    await tester.pumpWidget(_buildTourHarness(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Launch Tour'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 5'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 5'), findsNothing);
    expect(controller.isActive.value, isFalse);
    expect(controller.hasCompletedTour, isTrue);
    expect(controller.isPendingAfterOnboarding, isFalse);
  });

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in [const Locale('en', 'US'), const Locale('pt', 'BR')]) {
      testWidgets(
        'renders cleanly in ${themeMode.name} theme (${locale.toLanguageTag()}) at 1.3x TextScaler on 360x800',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final controller = Get.put(AppTourController());
          await tester.pumpWidget(
            _buildTourHarness(
              controller: controller,
              themeMode: themeMode,
              locale: locale,
              textScale: 1.3,
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Launch Tour'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('1 / 5'), findsOneWidget);

          final nextLabel = locale.languageCode == 'pt' ? 'Próximo' : 'Next';
          // Step through remaining stops including bottom-anchored steps
          for (var step = 2; step <= 5; step++) {
            await tester.tap(find.text(nextLabel));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('$step / 5'), findsOneWidget);
          }

          controller.complete();
          await tester.pumpAndSettle();
        },
      );
    }
  }
}
