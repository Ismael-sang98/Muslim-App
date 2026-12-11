import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/prayer_row.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/daily_prayer_times.dart';
import '../../domain/prayer_key.dart';

/// The six markers of the day with their exclusive statuses, revealed inside
/// the next prayer card (ADR 0005, docs/05 §2 `PrayerRow`). Rows fade in one
/// after another each time the list appears.
class TodayPrayersList extends StatelessWidget {
  const TodayPrayersList({
    super.key,
    required this.today,
    required this.now,
    required this.current,
    required this.next,
  });

  final DailyPrayerTimes today;
  final DateTime now;
  final PrayerKey? current;
  final PrayerKey? next;

  PrayerRowStatus _statusOf(PrayerKey key) {
    if (key == current) return PrayerRowStatus.current;
    if (key == next) return PrayerRowStatus.next;
    final at = today.dateTimeOf(key);
    if (at != null && at.isBefore(now)) return PrayerRowStatus.passed;
    return PrayerRowStatus.upcoming;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, key) in PrayerKey.values.indexed)
          PrayerRow(
                name: prayerName(l10n, key.id),
                time: today.timeOf(key),
                status: _statusOf(key),
              )
              .animate(delay: AppMotion.of(context, AppMotion.stagger(index)))
              .fadeIn(
                duration: AppMotion.of(context, AppMotion.standard),
                curve: AppMotion.curve,
              ),
      ],
    );
  }
}
