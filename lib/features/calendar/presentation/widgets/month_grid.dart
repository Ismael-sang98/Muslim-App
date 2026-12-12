import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/time/clock.dart';
import '../../../prayer_times/domain/daily_prayer_times.dart';
import '../../application/calendar_providers.dart';
import '../../domain/calendar_rules.dart';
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
    int? today,
  ) {
    if (day == null) return const SizedBox.shrink();
    final times = days[day];
    return DayCell(
      day: day,
      isToday: day == today,
      onTap: times == null
          ? null
          : () => unawaited(showDayDetail(context, times)),
    );
  }
}
