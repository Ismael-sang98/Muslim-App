import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/localized_names.dart';
import '../../domain/calendar_rules.dart';

/// Monday-first weekday initials; Friday in bold `accentPositive`, never
/// in the next-prayer orange (ADR 0004).
class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.space8),
      child: Row(
        children: [
          for (var weekday = 1; weekday <= calendarWeekdays; weekday++)
            Expanded(
              child: Text(
                localizedWeekdayShort(lang, weekday),
                textAlign: TextAlign.center,
                style: weekday == calendarFriday
                    ? AppTypography.label.copyWith(
                        color: palette.accentPositive,
                        fontWeight: FontWeight.w700,
                      )
                    : AppTypography.label.copyWith(
                        color: palette.textSecondary,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}
