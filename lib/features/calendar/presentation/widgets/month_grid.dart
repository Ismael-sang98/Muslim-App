import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/time/clock.dart';
import '../../../prayer_times/domain/daily_prayer_times.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/calendar_providers.dart';
import '../../domain/calendar_rules.dart';
import '../../domain/hijri_days.dart';
import '../hijri_labels.dart';
import 'day_cell.dart';
import 'day_detail_sheet.dart';

/// Six weeks of [month], Monday first, [rowHeight] each.
class MonthGrid extends ConsumerWidget {
  const MonthGrid({super.key, required this.month, required this.rowHeight});

  /// Day 1 of the month shown.
  final DateTime month;

  /// See [calendarRowHeight].
  final double rowHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(calendarMonthDaysProvider(month));
    final hijri = ref.watch(calendarMonthHijriProvider(month));
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(
      currentTimeProvider.select(
        (now) => DateTime(now.year, now.month, now.day),
      ),
    );
    final layout = calendarLayout(month);
    final todayHere = today.year == month.year && today.month == month.month
        ? today.day
        : null;
    return Column(
      children: [
        for (var week = 0; week < calendarWeeks; week++)
          SizedBox(
            height: rowHeight,
            child: Row(
              children: [
                for (var col = 0; col < calendarWeekdays; col++)
                  Expanded(
                    child: _cell(
                      context,
                      calendarDayAt(layout, week * calendarWeekdays + col),
                      days,
                      hijri,
                      l10n,
                      todayHere,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(
    BuildContext context,
    int? day,
    Map<int, DailyPrayerTimes> days,
    Map<int, HijriDate> hijri,
    AppLocalizations l10n,
    int? today,
  ) {
    if (day == null) return const SizedBox.shrink();
    final times = days[day];
    final date = hijri[day]!;
    return DayCell(
      day: day,
      hijri: hijriCellLabel(l10n, date),
      hijriMonthStart: date.day == 1,
      semanticsLabel: l10n.calendarDaySemantics(day, hijriFull(l10n, date)),
      isToday: day == today,
      onTap: times == null
          ? null
          : () => unawaited(showDayDetail(context, times)),
    );
  }
}
