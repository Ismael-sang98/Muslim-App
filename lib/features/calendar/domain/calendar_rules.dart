import '../../prayer_times/domain/daily_prayer_times.dart';

/// Months reachable on each side of the current one (PRD M7.1).
const int calendarMonthRange = 500;

/// Weeks shown by every month grid (docs/05 §3 `Calendar`: 6 × 7).
const int calendarWeeks = 6;

/// Days per grid row, Monday first.
const int calendarWeekdays = 7;

/// `DateTime.friday`, highlighted in the weekday row.
const int calendarFriday = DateTime.friday;

/// The month [offset] months after the month of [now] (day 1).
DateTime calendarMonthAt(DateTime now, int offset) =>
    DateTime(now.year, now.month + offset);

/// Layout of one month: [leadingBlanks] empty cells before day 1 (Monday
/// first) and [daysInMonth].
typedef CalendarMonthLayout = ({int leadingBlanks, int daysInMonth});

CalendarMonthLayout calendarLayout(DateTime month) => (
  leadingBlanks: DateTime(month.year, month.month).weekday - DateTime.monday,
  daysInMonth: DateTime(month.year, month.month + 1, 0).day,
);

/// Day of the month shown in grid cell [index] (0-based, row by row), or
/// `null` for a blank cell.
int? calendarDayAt(CalendarMonthLayout layout, int index) {
  final day = index - layout.leadingBlanks + 1;
  return day >= 1 && day <= layout.daysInMonth ? day : null;
}

/// The loaded days of [month], by day of the month. Days missing from the
/// loaded schedule have no entry and cannot be opened (PRD M7.2, DEF-11).
Map<int, DailyPrayerTimes> calendarDaysOf(
  List<DailyPrayerTimes> days,
  DateTime month,
) => {
  for (final times in days)
    if (times.day case final day?
        when day.year == month.year && day.month == month.month)
      day.day: times,
};
