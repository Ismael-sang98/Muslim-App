import 'package:flutter/painting.dart';

/// Brand and graphic colours shared by both themes
/// (docs/05_UI_UX_DESIGN.md §1.1 and §1.3).
///
/// Theme-dependent roles (text, surfaces, accents) live in `AppPalette`.
abstract final class AppColors {
  // ── Brand (§1.1) ───────────────────────────────────────────────────────────
  /// Main accent; graphics only on light backgrounds (≥ 3:1).
  static const Color brandGreen = Color(0xFF2EA85D);

  /// Filled buttons and green text on white (5.35:1 with white).
  static const Color brandGreenStrong = Color(0xFF1F7A44);

  /// Secondary accents on dark backgrounds.
  static const Color brandGreenLight = Color(0xFF56BC7C);

  /// Navigation bar, selection sheets, app bars.
  static const Color brandGreenDark = Color(0xFF124225);

  /// Dark background base, navigation bar in the dark theme.
  static const Color brandGreenDeep = Color(0xFF0C2A19);

  /// Next prayer, countdown, active tab — on dark backgrounds only.
  static const Color accentOrange = Color(0xFFFF9000);

  /// Same role as [accentOrange] on light backgrounds (5.36:1 on white).
  static const Color accentOrangeOnLight = Color(0xFFA35700);

  /// Exact-alarm banner (white text 5.02:1).
  static const Color warningAmber = Color(0xFFB45309);

  /// Compass north, destructive actions.
  static const Color danger = Color(0xFFEF5350);

  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color ink = Color(0xFF1E1E1E);

  // ── Prayers (§1.3) ─────────────────────────────────────────────────────────
  static const Color prayerImsak = Color(0xFF5E81F4);
  static const Color prayerGunes = Color(0xFFFF9000);
  static const Color prayerOgle = Color(0xFF00BCD4);
  static const Color prayerIkindi = Color(0xFF4CAF50);
  static const Color prayerAksam = Color(0xFFE91E63);
  static const Color prayerYatsi = Color(0xFF9C27B0);

  // ── Settings sections (§1.3) ───────────────────────────────────────────────
  static const Color sectionAppearance = Color(0xFFFF9000);
  static const Color sectionLanguage = Color(0xFF00BCD4);
  static const Color sectionLocation = Color(0xFF2EA85D);
  static const Color sectionReminder = Color(0xFF0077FF);
  static const Color sectionNotifications = Color(0xFF9C27B0);
  static const Color sectionAbout = Color(0xFF56BC7C);

  // ── Elevation (§1.8) ───────────────────────────────────────────────────────
  /// `shadowNav`: `#40000000`, blur 4, offset (0, −3).
  /// `glowQibla`: halo of the aligned Qibla dial; [pulse] in `[0, 1]` moves
  /// its alpha from 0.15 to 0.35 over `AppMotion.ambient`.
  static BoxShadow glowQibla(double pulse) => BoxShadow(
    color: brandGreen.withValues(alpha: 0.15 + 0.2 * pulse),
    blurRadius: 40,
    spreadRadius: 12,
  );

  /// Static `glowQibla` when animations are off.
  static const double glowQiblaStill = 0.5;

  static const List<BoxShadow> shadowNav = [
    BoxShadow(color: Color(0x40000000), offset: Offset(0, -3), blurRadius: 4),
  ];
}
