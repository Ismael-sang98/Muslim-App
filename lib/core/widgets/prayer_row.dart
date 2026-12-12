import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Position of a time marker relative to now (docs/05_UI_UX_DESIGN.md §2).
enum PrayerRowStatus { passed, current, next, upcoming }

/// One time marker: name on the left, `HH : MM` on the right.
/// `current` is filled with `accentNext`, `next` is outlined, `passed` is
/// dimmed with `passedPrayerOpacity`.
class PrayerRow extends StatelessWidget {
  const PrayerRow({
    super.key,
    required this.name,
    required this.time,
    this.status = PrayerRowStatus.upcoming,
    this.icon,
    this.iconColor,
  });

  static const double height = 56;
  static const double nextBorderWidth = 1.5;
  static const double currentFillAlpha = 0.85;

  final String name;

  /// `HH:MM`; shown as `HH : MM`.
  final String time;
  final PrayerRowStatus status;

  /// Optional leading icon (calendar day sheet), tinted [iconColor].
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final isCurrent = status == PrayerRowStatus.current;
    final foreground = isCurrent
        ? AppColors.brandGreenDeep
        : palette.textPrimary;
    return AnimatedOpacity(
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      opacity: status == PrayerRowStatus.passed
          ? palette.passedPrayerOpacity
          : 1,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.standard),
        curve: AppMotion.curve,
        height: height,
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space12,
          vertical: AppSpacing.space4,
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space16),
        decoration: BoxDecoration(
          color: isCurrent
              ? palette.accentNext.withValues(alpha: currentFillAlpha)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.xxl),
          border: status == PrayerRowStatus.next
              ? Border.all(color: palette.accentNext, width: nextBorderWidth)
              : null,
        ),
        child: Row(
          children: [
            if (icon case final leading?) ...[
              ExcludeSemantics(
                child: Icon(
                  leading,
                  size: AppIconSize.md,
                  color: iconColor ?? foreground,
                ),
              ),
              const SizedBox(width: AppSpacing.space12),
            ],
            Expanded(
              child: Text(
                name,
                style: AppTypography.bodyLarge.copyWith(
                  color: foreground,
                  fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            Text(
              time.replaceAll(':', ' : '),
              style: AppTypography.bodyLarge.copyWith(
                color: foreground,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
