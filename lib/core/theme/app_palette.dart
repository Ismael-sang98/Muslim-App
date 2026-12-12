import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Colour and opacity of one decorative blob (docs/05 §1.4).
@immutable
class BlobTint {
  const BlobTint(this.color, this.opacity);

  final Color color;
  final double opacity;

  static BlobTint lerp(BlobTint a, BlobTint b, double t) => BlobTint(
    Color.lerp(a.color, b.color, t)!,
    lerpDouble(a.opacity, b.opacity, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is BlobTint && other.color == color && other.opacity == opacity;

  @override
  int get hashCode => Object.hash(color, opacity);
}

/// Theme-dependent semantic colours (docs/05_UI_UX_DESIGN.md §1.2, §1.4,
/// §1.8). Read with `AppPalette.of(context)`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.backgroundBase,
    required this.backgroundGradientTop,
    required this.backgroundGradientBottom,
    required this.surface,
    required this.glassFill,
    required this.glassFillEnd,
    required this.glassBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.divider,
    required this.accentNext,
    required this.accentPositive,
    required this.buttonFilledBg,
    required this.buttonFilledFg,
    required this.navBarBg,
    required this.navIconActive,
    required this.navIconInactive,
    required this.skeletonHighlight,
    this.artworkTint,
    this.silhouetteTint,
    required this.passedPrayerOpacity,
    required this.shadowCard,
    required this.blobs,
  });

  final Color backgroundBase;
  final Color backgroundGradientTop;
  final Color backgroundGradientBottom;

  /// Opaque cards and sheets.
  final Color surface;

  /// Glass fill, top-left and bottom-right of its gradient.
  final Color glassFill;
  final Color glassFillEnd;
  final Color glassBorder;
  final Color textPrimary;
  final Color textSecondary;

  /// Only for text ≥ 14 px.
  final Color textMuted;
  final Color divider;

  /// Next prayer highlight.
  final Color accentNext;
  final Color accentPositive;
  final Color buttonFilledBg;
  final Color buttonFilledFg;
  final Color navBarBg;
  final Color navIconActive;
  final Color navIconInactive;
  final Color skeletonHighlight;
  final double passedPrayerOpacity;
  final List<BoxShadow> shadowCard;

  /// Tint of the white calligraphy logo; `null` keeps it white (dark).
  final Color? artworkTint;

  /// Tint of the black mosque silhouette; `null` keeps it black (dark).
  final Color? silhouetteTint;

  /// The four `BlobBackground` blobs, top-left first.
  final List<BlobTint> blobs;

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? dark;

  static final AppPalette dark = AppPalette(
    backgroundBase: AppColors.brandGreenDeep,
    backgroundGradientTop: const Color(0xFF1A3025),
    backgroundGradientBottom: const Color(0xFF0A1510),
    surface: const Color(0xFF153624),
    glassFill: AppColors.white.withValues(alpha: 0.16),
    glassFillEnd: AppColors.white.withValues(alpha: 0.096),
    // Green, never white: a white rim reads as a hard line on the dark green
    // background.
    glassBorder: AppColors.brandGreenLight.withValues(alpha: 0.14),
    textPrimary: AppColors.white,
    textSecondary: const Color(0xFFB6BFBA),
    textMuted: const Color(0xFF9EAAA3),
    divider: AppColors.white.withValues(alpha: 0.07),
    accentNext: AppColors.accentOrange,
    accentPositive: AppColors.brandGreenLight,
    buttonFilledBg: AppColors.brandGreenStrong,
    buttonFilledFg: AppColors.white,
    navBarBg: AppColors.brandGreenDeep,
    navIconActive: AppColors.accentOrange,
    navIconInactive: AppColors.white.withValues(alpha: 0.6),
    skeletonHighlight: AppColors.white.withValues(alpha: 0.25),
    passedPrayerOpacity: 0.35,
    shadowCard: [
      BoxShadow(
        color: AppColors.black.withValues(alpha: 0.20),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
    ],
    blobs: const [
      BlobTint(AppColors.brandGreen, 0.50),
      BlobTint(AppColors.brandGreenLight, 0.42),
      BlobTint(AppColors.brandGreenDark, 0.50),
      BlobTint(AppColors.brandGreen, 0.30),
    ],
  );

  static final AppPalette light = AppPalette(
    backgroundBase: const Color(0xFFEEF5F0),
    backgroundGradientTop: const Color(0xFFF4FAF6),
    backgroundGradientBottom: const Color(0xFFE3EFE7),
    // Sage, never white: dialogs and sheets read as part of the app.
    surface: const Color(0xFFE3EFE7),
    // Green-tinted veil like the dark theme's glass, never an opaque white
    // slab on the green background (ADR 0005 §5).
    glassFill: AppColors.brandGreenLight.withValues(alpha: 0.16),
    glassFillEnd: AppColors.brandGreenLight.withValues(alpha: 0.07),
    glassBorder: AppColors.brandGreenDeep.withValues(alpha: 0.12),
    textPrimary: AppColors.ink,
    textSecondary: const Color(0xFF5F6B66),
    textMuted: const Color(0xFF5F6B66),
    divider: AppColors.brandGreenDeep.withValues(alpha: 0.09),
    accentNext: AppColors.accentOrangeOnLight,
    accentPositive: AppColors.brandGreenStrong,
    buttonFilledBg: AppColors.brandGreenDark,
    buttonFilledFg: AppColors.white,
    navBarBg: AppColors.brandGreenDark,
    navIconActive: AppColors.accentOrange,
    navIconInactive: AppColors.white.withValues(alpha: 0.6),
    skeletonHighlight: const Color(0xFFE3EFE7),
    // White artwork vanishes and black artwork weighs on mint (ADR 0003).
    artworkTint: AppColors.brandGreenStrong,
    silhouetteTint: AppColors.brandGreenStrong.withValues(alpha: 0.22),
    passedPrayerOpacity: 0.45,
    shadowCard: [
      BoxShadow(
        // Green, not black: it shows through the translucent glass and a
        // neutral shadow turns the veil grey (ADR 0005 §5).
        color: AppColors.brandGreenDeep.withValues(alpha: 0.06),
        blurRadius: 20,
        offset: const Offset(0, 6),
      ),
    ],
    blobs: const [
      BlobTint(AppColors.brandGreen, 0.18),
      BlobTint(AppColors.brandGreenLight, 0.16),
      BlobTint(AppColors.brandGreen, 0.10),
      BlobTint(AppColors.brandGreenLight, 0.12),
    ],
  );

  @override
  AppPalette copyWith({Color? textPrimary, Color? accentNext}) => AppPalette(
    backgroundBase: backgroundBase,
    backgroundGradientTop: backgroundGradientTop,
    backgroundGradientBottom: backgroundGradientBottom,
    surface: surface,
    glassFill: glassFill,
    glassFillEnd: glassFillEnd,
    glassBorder: glassBorder,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary,
    textMuted: textMuted,
    divider: divider,
    accentNext: accentNext ?? this.accentNext,
    accentPositive: accentPositive,
    buttonFilledBg: buttonFilledBg,
    buttonFilledFg: buttonFilledFg,
    navBarBg: navBarBg,
    navIconActive: navIconActive,
    navIconInactive: navIconInactive,
    skeletonHighlight: skeletonHighlight,
    artworkTint: artworkTint,
    silhouetteTint: silhouetteTint,
    passedPrayerOpacity: passedPrayerOpacity,
    shadowCard: shadowCard,
    blobs: blobs,
  );

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      backgroundBase: c(backgroundBase, other.backgroundBase),
      backgroundGradientTop: c(
        backgroundGradientTop,
        other.backgroundGradientTop,
      ),
      backgroundGradientBottom: c(
        backgroundGradientBottom,
        other.backgroundGradientBottom,
      ),
      surface: c(surface, other.surface),
      glassFill: c(glassFill, other.glassFill),
      glassFillEnd: c(glassFillEnd, other.glassFillEnd),
      glassBorder: c(glassBorder, other.glassBorder),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textMuted: c(textMuted, other.textMuted),
      divider: c(divider, other.divider),
      accentNext: c(accentNext, other.accentNext),
      accentPositive: c(accentPositive, other.accentPositive),
      buttonFilledBg: c(buttonFilledBg, other.buttonFilledBg),
      buttonFilledFg: c(buttonFilledFg, other.buttonFilledFg),
      navBarBg: c(navBarBg, other.navBarBg),
      navIconActive: c(navIconActive, other.navIconActive),
      navIconInactive: c(navIconInactive, other.navIconInactive),
      skeletonHighlight: c(skeletonHighlight, other.skeletonHighlight),
      artworkTint: t < 0.5 ? artworkTint : other.artworkTint,
      silhouetteTint: t < 0.5 ? silhouetteTint : other.silhouetteTint,
      passedPrayerOpacity: lerpDouble(
        passedPrayerOpacity,
        other.passedPrayerOpacity,
        t,
      )!,
      shadowCard: BoxShadow.lerpList(shadowCard, other.shadowCard, t)!,
      blobs: [
        for (var i = 0; i < blobs.length; i++)
          BlobTint.lerp(blobs[i], other.blobs[i], t),
      ],
    );
  }
}
