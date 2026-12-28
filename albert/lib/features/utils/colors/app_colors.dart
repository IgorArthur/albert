import 'package:flutter/material.dart';

class AppColors {
  static const Color transparent = Colors.transparent;

  // ── Dark palette constants (preserved for existing callers) ───────────────
  static const Color background = Color(0xFF0F0E0E);

  static const Color surface = Color(0xFF1E1D1C);
  static const Color surfaceCard = Color(0xFF181717);
  static const Color surfaceLight = Color(0xFF2B2A29);

  static const Color neutral0 = Color(0xFF0A0A0A);
  static const Color neutral30 = Color(0xFF2C2C2E);
  static const Color neutral60 = Color(0xFF8E8E8E);
  static const Color neutral100 = Colors.white;

  static const Color primary100 = Color(0xFFFF5E3A);
  static const Color primaryGradientStart = Color(0xFFFF8A50);
  static const Color error100 = Color(0xFFFF453A);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryGradientStart, primary100],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Warm Light palette constants ──────────────────────────────────────────
  static const Color lightBackground = Color(0xFFFAF8F6);
  static const Color lightCard = Color(0xFFF2EEE9);
  static const Color lightElevated = Color(0xFFFFFFFF);

  // ── Theme-aware semantic helpers (WCAG AA >= 4.5:1 across Dark & Light) ──
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color scaffoldBg(BuildContext context) =>
      isDark(context) ? background : lightBackground;

  static Color cardSurface(BuildContext context) =>
      isDark(context) ? surfaceCard : lightCard;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? const Color(0xFFF5F3F0) : const Color(0xFF171514);

  static Color textMuted(BuildContext context) =>
      isDark(context) ? const Color(0xFF9E9893) : const Color(0xFF5F5A56);

  static Color accentText(BuildContext context) =>
      isDark(context) ? const Color(0xFFFF7452) : const Color(0xFFC23616);

  static Color surfaceElevated(BuildContext context) =>
      isDark(context) ? surfaceLight : lightElevated;

  static Color inputFill(BuildContext context) =>
      isDark(context) ? neutral0 : lightElevated;

  static Color hairline(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.08);

  static Color trackBg(BuildContext context) => isDark(context)
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.black.withValues(alpha: 0.08);

  static Color statusSuccessText(BuildContext context) =>
      isDark(context) ? const Color(0xFF6EE787) : const Color(0xFF1B6E2D);
}
