import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../l10n/app_localizations.dart';

/// "December 2026" between the previous and next month arrows. The title
/// slides in the direction of travel.
class CalendarMonthHeader extends StatelessWidget {
  const CalendarMonthHeader({
    super.key,
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final name = localizedMonth(lang, month.month);
    final title =
        '${name.isEmpty ? '' : name[0].toUpperCase()}'
        '${name.length > 1 ? name.substring(1) : ''} ${month.year}';
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          color: palette.textPrimary,
          tooltip: l10n.previousMonth,
          onPressed: onPrevious,
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppMotion.of(context, AppMotion.standard),
            switchInCurve: AppMotion.curve,
            switchOutCurve: AppMotion.exitCurve,
            transitionBuilder: (child, animation) =>
                AppMotion.fadeSlideTransition(
                  animation: animation,
                  child: child,
                ),
            child: Semantics(
              key: ValueKey(month),
              liveRegion: true,
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.titleSmall.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded),
          color: palette.textPrimary,
          tooltip: l10n.nextMonth,
          onPressed: onNext,
        ),
      ],
    );
  }
}
