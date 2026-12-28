import 'package:albert/features/navigation_bar/presentation/widgets/custom_navigation_bar.dart';
import 'package:albert/features/navigation_bar/presentation/widgets/getx/navigation_bar_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/l10n/app_translations.dart';
import 'package:albert/features/utils/widgets/tactile_press.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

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

Widget _buildNavTestHarness({
  required int selectedIndex,
  ValueChanged<int>? onDestinationSelected,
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
    home: Scaffold(
      body: const SizedBox.expand(),
      bottomNavigationBar: CustomNavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
      ),
    ),
  );
}

void main() {
  setUp(() {
    Get.reset();
    TextSizeManager.setSize(TextSize.normal);
    Get.put<NavigationBarController>(NavigationBarController());
  });

  tearDown(() {
    TextSizeManager.setSize(TextSize.normal);
    Get.reset();
  });

  testWidgets(
    'Renders 5 destinations in exact order (Home=0, Workouts=1, Coach=2, Progress=3, Profile=4) with Coach centered',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final selectedIndices = <int>[];

      await tester.pumpWidget(
        _buildNavTestHarness(
          selectedIndex: 0,
          onDestinationSelected: selectedIndices.add,
        ),
      );
      await tester.pumpAndSettle();

      const expectedLabels = ['Home', 'Workouts', 'Coach', 'Progress', 'Profile'];
      for (final label in expectedLabels) {
        expect(find.text(label), findsOneWidget);
      }

      // Guard against Scaffold.bottomNavigationBar unbounded vertical expansion:
      // the bar must stay compact at the bottom of the 800px screen, with Coach
      // aligned on the same horizontal row inside the bar as the other tabs.
      final navRect = tester.getRect(find.byType(CustomNavigationBar));
      expect(navRect.height, lessThan(110.0));
      expect(navRect.bottom, closeTo(800.0, 0.5));
      expect(navRect.top, greaterThan(690.0));

      // Verify strict left-to-right ordering, bottom-bar vertical alignment, and centered Coach at index 2
      final centers = expectedLabels
          .map((label) => tester.getCenter(find.text(label)))
          .toList();
      for (var i = 0; i < centers.length - 1; i++) {
        expect(
          centers[i].dx,
          lessThan(centers[i + 1].dx),
          reason: '${expectedLabels[i]} should be to the left of ${expectedLabels[i + 1]}',
        );
      }
      expect(centers[2].dx, closeTo(180.0, 2.0));
      expect(centers[2].dy, closeTo(centers[0].dy, 1.0));

      // Verify all flanking icons align on the exact same vertical center spine as the 44x44 Coach icon
      final coachIconDy = tester.getCenter(find.byIcon(Icons.auto_awesome)).dy;
      final homeIconDy = tester.getCenter(find.byIcon(Icons.home_rounded)).dy;
      final workoutsIconDy =
          tester.getCenter(find.byIcon(Icons.fitness_center_outlined)).dy;
      expect(homeIconDy, closeTo(coachIconDy, 0.5));
      expect(workoutsIconDy, closeTo(coachIconDy, 0.5));

      // Verify tapping each item dispatches indices 0..4
      for (var i = 0; i < expectedLabels.length; i++) {
        await tester.tap(find.text(expectedLabels[i]));
        await tester.pumpAndSettle();
      }
      expect(selectedIndices, [0, 1, 2, 3, 4]);
    },
  );

  testWidgets(
    'Centered Coach button calls onDestinationSelected(2) and enforces >= 48x48dp hit target',
    (tester) async {
      int? tappedIndex;

      await tester.pumpWidget(
        _buildNavTestHarness(
          selectedIndex: 0,
          onDestinationSelected: (index) => tappedIndex = index,
        ),
      );
      await tester.pumpAndSettle();

      final coachTactileFinder = find.ancestor(
        of: find.text('Coach'),
        matching: find.byType(TactilePress),
      );
      expect(coachTactileFinder, findsOneWidget);

      final hitSize = tester.getSize(coachTactileFinder);
      expect(hitSize.width, greaterThanOrEqualTo(48.0));
      expect(hitSize.height, greaterThanOrEqualTo(48.0));

      await tester.tap(coachTactileFinder);
      await tester.pumpAndSettle();

      expect(tappedIndex, 2);
    },
  );

  for (final themeMode in [ThemeMode.light, ThemeMode.dark]) {
    for (final locale in [const Locale('en', 'US'), const Locale('pt', 'BR')]) {
      testWidgets(
        'Renders cleanly in ${themeMode.name} theme (${locale.toLanguageTag()}) at 1.3x TextScaler on 360x800 viewport without overflow',
        (tester) async {
          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _buildNavTestHarness(
              selectedIndex: 2,
              themeMode: themeMode,
              locale: locale,
              textScale: 1.3,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Coach'), findsOneWidget);
        },
      );
    }
  }
}
