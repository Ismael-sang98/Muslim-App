import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/prayer_row.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../prayer_times/domain/daily_prayer_times.dart';
import '../../../prayer_times/domain/prayer_key.dart';
import '../../../prayer_times/presentation/prayer_visuals.dart';
import '../../../quran/presentation/widgets/quran_sheet.dart';

/// Opens the `DayDetail` sheet of [times] (docs/05 §3 `Calendar`).
Future<void> showDayDetail(BuildContext context, DailyPrayerTimes times) =>
    showQuranSheet<void>(
      context,
      fitContent: true,
      builder: (_) => DayDetailSheet(times: times),
    );

/// Date, Diyanet hijri date and the six times, each with its Material icon.
class DayDetailSheet extends StatelessWidget {
  const DayDetailSheet({super.key, required this.times});

  final DailyPrayerTimes times;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final day = times.day;
    final title = day == null
        ? times.date
        : '${localizedWeekdayFull(lang, day.weekday)} ${day.day} '
              '${localizedMonth(lang, day.month)} ${day.year}';
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenMargin + AppSpacing.space12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: AppTypography.title.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (times.dateHijri.isNotEmpty)
                  Text(
                    times.dateHijri,
                    style: AppTypography.bodySmall.copyWith(
                      color: palette.accentPositive,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.space12),
          for (final key in PrayerKey.values)
            PrayerRow(
              name: prayerName(l10n, key.id),
              time: times.timeOf(key),
              icon: prayerIcon(key),
              iconColor: prayerColor(key),
            ),
        ],
      ),
    );
  }
}
