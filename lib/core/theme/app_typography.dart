import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Type scale (docs/05_UI_UX_DESIGN.md §1.5). Styles carry no colour:
/// apply one from `AppPalette` (or rely on the theme's `TextTheme`).
abstract final class AppTypography {
  /// Upper bound of the text scale for [displayHero] only (A11Y-04).
  static const double displayHeroMaxScale = 1.3;

  /// Default size of [arabicVerse]; readers may pick 16–40.
  static const double arabicVerseDefaultSize = 24;

  /// Next prayer time.
  static TextStyle get displayHero => GoogleFonts.spaceGrotesk(
    fontSize: 96,
    fontWeight: FontWeight.w600,
    height: 1.0,
    letterSpacing: -2,
  );

  /// Countdown, tabular digits so it does not jitter every second.
  static TextStyle get countdown => GoogleFonts.outfit(
    fontSize: 36,
    fontWeight: FontWeight.w500,
    height: 1.1,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get display => _poppins(32, FontWeight.w700, 1.2);
  static TextStyle get headline => _poppins(24, FontWeight.w600, 1.25);
  static TextStyle get titleLarge => _poppins(20, FontWeight.w600, 1.3);
  static TextStyle get title => _poppins(18, FontWeight.w600, 1.3);
  static TextStyle get titleSmall => _poppins(16, FontWeight.w500, 1.35);
  static TextStyle get bodyLarge => _poppins(15, FontWeight.w400, 1.5);
  static TextStyle get body => _poppins(14, FontWeight.w400, 1.5);
  static TextStyle get bodySmall => _poppins(13, FontWeight.w400, 1.45);
  static TextStyle get label => _poppins(12, FontWeight.w500, 1.3);
  static TextStyle get caption =>
      _poppins(11, FontWeight.w400, 1.3, letterSpacing: 0.3);

  /// Uppercase section labels: apply `toUpperCase()` to the text.
  static TextStyle get overline =>
      _poppins(11, FontWeight.w500, 1.2, letterSpacing: 3);

  /// Quran reading; [size] follows the reader's preference.
  static TextStyle arabicVerse({double size = arabicVerseDefaultSize}) =>
      TextStyle(fontFamily: 'ScheherazadeNew', fontSize: size, height: 2.0);

  /// Verse of the day card (max 4 lines).
  static const TextStyle arabicCard = TextStyle(
    fontFamily: 'ScheherazadeNew',
    fontSize: 23,
    height: 2.0,
  );

  /// Arabic surah names.
  static const TextStyle arabicTitle = TextStyle(
    fontFamily: 'Lateef',
    fontWeight: FontWeight.w300,
    fontSize: 24,
    height: 1.4,
  );

  /// Qibla dial: north letter (docs/05 §3 `Qibla`).
  static const TextStyle compassNorth = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w800,
  );

  /// Qibla dial: E, S, W.
  static const TextStyle compassCardinal = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
  );

  /// Qibla dial: NE, SE, SW, NW.
  static const TextStyle compassIntercardinal = TextStyle(
    fontSize: 9,
    fontWeight: FontWeight.w600,
  );

  /// Kaaba glyph of the Qibla marker.
  static const TextStyle compassMarker = TextStyle(fontSize: 15);

  /// Material text theme built on the scale, coloured for a theme.
  static TextTheme textTheme({
    required Color primary,
    required Color secondary,
  }) => TextTheme(
    displayLarge: display.copyWith(color: primary),
    displayMedium: headline.copyWith(color: primary),
    headlineLarge: headline.copyWith(color: primary),
    headlineMedium: titleLarge.copyWith(color: primary),
    titleLarge: title.copyWith(color: primary),
    titleMedium: titleSmall.copyWith(color: primary),
    titleSmall: body.copyWith(color: primary, fontWeight: FontWeight.w600),
    bodyLarge: bodyLarge.copyWith(color: primary),
    bodyMedium: body.copyWith(color: primary),
    bodySmall: bodySmall.copyWith(color: secondary),
    labelLarge: body.copyWith(color: primary, fontWeight: FontWeight.w600),
    labelMedium: label.copyWith(color: primary),
    labelSmall: caption.copyWith(color: secondary),
  );

  static TextStyle _poppins(
    double size,
    FontWeight weight,
    double height, {
    double? letterSpacing,
  }) => GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
  );
}
