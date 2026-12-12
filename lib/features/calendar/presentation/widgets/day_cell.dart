import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/calendar_rules.dart';

/// One day of the month grid: the Gregorian day, the Hijri day below it in
/// `caption` (with the abbreviated month on a Hijri month's first day, in
/// `accentPositive`, ADR 0006). Today is ringed in `accentNext` (its only
/// use on this screen); a day with loaded times is `textPrimary` and opens
/// its sheet; a day without is `textMuted` and inert (PRD M7.2).
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    required this.hijri,
    required this.hijriMonthStart,
    required this.semanticsLabel,
    required this.isToday,
    required this.onTap,
  });

  final int day;

  /// Caption under the day ("3", or "1 Rec").
  final String hijri;
  final bool hijriMonthStart;

  /// "12, 3 Recep 1448".
  final String semanticsLabel;
  final bool isToday;

  /// `null` when the day has no loaded times.
  final VoidCallback? onTap;

  static const double _diameter = 48;
  static const double _ringWidth = 1.5;
  static const double _inertAlpha = 0.7;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onTap != null;
    final dayColor = isToday
        ? palette.accentNext
        : (enabled ? palette.textPrimary : palette.textMuted);
    final hijriColor = hijriMonthStart
        ? palette.accentPositive
        : palette.textSecondary;
    return Center(
      child: Semantics(
        button: enabled,
        selected: isToday,
        label: semanticsLabel,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: _diameter,
          child: Material(
            type: MaterialType.transparency,
            shape: CircleBorder(
              side: isToday
                  ? BorderSide(color: palette.accentNext, width: _ringWidth)
                  : BorderSide.none,
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: AppMotion.of(context, AppMotion.fast),
                    style: AppTypography.bodyLarge.copyWith(
                      color: dayColor,
                      height: 1.1,
                      fontWeight: isToday || enabled
                          ? FontWeight.w600
                          : FontWeight.w400,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    child: Text(day.toString()),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space2,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        hijri,
                        maxLines: 1,
                        style: AppTypography.caption.copyWith(
                          height: 1.1,
                          letterSpacing: 0,
                          fontWeight: hijriMonthStart
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: enabled || hijriMonthStart
                              ? hijriColor
                              : hijriColor.withValues(alpha: _inertAlpha),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Height of a grid row for [available] grid height: rows share it, from
/// 52 px (two lines of text, ADR 0006) up to 64 px so the card hugs the
/// month instead of stretching on tall screens.
double calendarRowHeight(double available) =>
    (available / calendarWeeks).clamp(_minRow, _maxRow);

const double _minRow = AppSpacing.minTouchTarget + AppSpacing.space4;
const double _maxRow = AppSpacing.space32 * 2;
