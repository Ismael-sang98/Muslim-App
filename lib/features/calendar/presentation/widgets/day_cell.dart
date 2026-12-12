import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/calendar_rules.dart';

/// One day of the month grid. Today is ringed in `accentNext` (its only use
/// on this screen); a day with loaded times is `textPrimary` and opens its
/// sheet; a day without is `textMuted` and inert (PRD M7.2).
class DayCell extends StatelessWidget {
  const DayCell({
    super.key,
    required this.day,
    required this.isToday,
    required this.onTap,
  });

  final int day;
  final bool isToday;

  /// `null` when the day has no loaded times.
  final VoidCallback? onTap;

  static const double _diameter = 40;
  static const double _ringWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onTap != null;
    final color = isToday
        ? palette.accentNext
        : (enabled ? palette.textPrimary : palette.textMuted);
    return Center(
      child: Semantics(
        button: enabled,
        selected: isToday,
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
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: AppMotion.of(context, AppMotion.fast),
                  style: AppTypography.bodyLarge.copyWith(
                    color: color,
                    fontWeight: isToday || enabled
                        ? FontWeight.w600
                        : FontWeight.w400,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  child: Text(day.toString()),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Height of a grid row for [available] grid height: rows share it, from
/// the touch target (A11Y-02) up to a comfortable 64 px so the card hugs
/// the month instead of stretching on tall screens.
double calendarRowHeight(double available) =>
    (available / calendarWeeks).clamp(AppSpacing.minTouchTarget, _maxRow);

const double _maxRow = AppSpacing.space32 * 2;
