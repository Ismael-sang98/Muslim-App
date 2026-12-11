import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_colors.dart';
import 'package:namaz_vakti/core/theme/app_palette.dart';

/// WCAG 2.x relative luminance of an opaque colour.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG contrast ratio; a translucent [foreground] is composited on
/// [background] first.
double contrast(Color foreground, Color background) {
  final fg = Color.alphaBlend(foreground, background);
  final a = _luminance(fg);
  final b = _luminance(background);
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05);
}

const _text = 4.5; // A11Y-01, body text
const _graphic = 3.0; // icons and large text

void main() {
  test('the WCAG formula matches known references', () {
    expect(contrast(AppColors.black, AppColors.white), closeTo(21, 0.01));
    expect(contrast(AppColors.white, AppColors.white), closeTo(1, 0.001));
    // Values quoted in docs/05_UI_UX_DESIGN.md §1.1.
    expect(
      contrast(AppColors.white, AppColors.brandGreenStrong),
      closeTo(5.35, 0.05),
    );
    expect(
      contrast(AppColors.accentOrangeOnLight, AppColors.white),
      closeTo(5.36, 0.05),
    );
  });

  final themes = {'dark': AppPalette.dark, 'light': AppPalette.light};
  for (final MapEntry(key: name, value: p) in themes.entries) {
    group('$name palette (§1.2)', () {
      final backgrounds = {
        'backgroundBase': p.backgroundBase,
        'surface': p.surface,
      };
      for (final MapEntry(key: bgName, value: bg) in backgrounds.entries) {
        test('text roles on $bgName ≥ 4.5:1', () {
          final roles = {
            'textPrimary': p.textPrimary,
            'textSecondary': p.textSecondary,
            'textMuted': p.textMuted,
            'accentPositive': p.accentPositive,
            'accentNext': p.accentNext,
          };
          for (final MapEntry(key: role, value: color) in roles.entries) {
            expect(
              contrast(color, bg),
              greaterThanOrEqualTo(_text),
              reason: '$role on $bgName',
            );
          }
        });
      }

      test('filled button label ≥ 4.5:1', () {
        expect(
          contrast(p.buttonFilledFg, p.buttonFilledBg),
          greaterThanOrEqualTo(_text),
        );
      });

      test('navigation icons ≥ 3:1 on the navigation bar', () {
        expect(
          contrast(p.navIconActive, p.navBarBg),
          greaterThanOrEqualTo(_graphic),
        );
        expect(
          contrast(p.navIconInactive, p.navBarBg),
          greaterThanOrEqualTo(_graphic),
        );
      });
    });
  }

  test('warning banner text ≥ 4.5:1', () {
    expect(
      contrast(AppColors.white, AppColors.warningAmber),
      greaterThanOrEqualTo(_text),
    );
  });

  test('A11Y-01: the brand orange is never readable text on light', () {
    expect(contrast(AppColors.accentOrange, AppColors.white), lessThan(_text));
    expect(AppPalette.light.accentNext, isNot(AppColors.accentOrange));
  });
}
