import 'package:meta/meta.dart';

import 'daily_prayer_times.dart';
import 'prayer_schedule_rules.dart';

/// The validated schedule of one month `YYYY-MM` for one district, plus the
/// first day of the next month when known (docs/GLOSSARY.md).
@immutable
class MonthlyPrayerSchedule {
  MonthlyPrayerSchedule({
    required this.monthKey,
    required List<DailyPrayerTimes> days,
    required this.cachedAt,
  }) : days = List.unmodifiable(days);

  final String monthKey;

  /// Sorted by date, one entry per date.
  final List<DailyPrayerTimes> days;

  /// When the month was fetched from the proxy.
  final DateTime cachedAt;

  /// The entry of [date]'s calendar day, or `null` when absent.
  DailyPrayerTimes? dayFor(DateTime date) {
    final key = dateKeyOf(date);
    for (final day in days) {
      if (day.date == key) return day;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is MonthlyPrayerSchedule &&
      other.monthKey == monthKey &&
      other.cachedAt == cachedAt &&
      _sameDays(other.days, days);

  @override
  int get hashCode => Object.hash(monthKey, cachedAt, Object.hashAll(days));

  static bool _sameDays(List<DailyPrayerTimes> a, List<DailyPrayerTimes> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
