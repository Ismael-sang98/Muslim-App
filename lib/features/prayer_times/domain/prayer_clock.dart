import 'package:meta/meta.dart';

import 'daily_prayer_times.dart';
import 'prayer_key.dart';
import 'prayer_schedule_rules.dart';

/// The next time marker and its instant (docs/GLOSSARY.md `nextPrayer`).
@immutable
class NextPrayer {
  const NextPrayer({
    required this.key,
    required this.time,
    required this.scheduledAt,
  });

  final PrayerKey key;

  /// `HH:MM` as published.
  final String time;
  final DateTime scheduledAt;

  @override
  bool operator ==(Object other) =>
      other is NextPrayer &&
      other.key == key &&
      other.time == time &&
      other.scheduledAt == scheduledAt;

  @override
  int get hashCode => Object.hash(key, time, scheduledAt);

  @override
  String toString() => 'NextPrayer(${key.id} at $scheduledAt)';
}

DailyPrayerTimes? _dayOf(List<DailyPrayerTimes> days, DateTime date) {
  final key = dateKeyOf(date);
  for (final day in days) {
    if (day.date == key) return day;
  }
  return null;
}

/// docs/01_PRD.md §5.6: first marker of today strictly after [now], else
/// tomorrow's imsak, else `null` (never invented — INV-01).
NextPrayer? nextPrayer(List<DailyPrayerTimes> days, DateTime now) {
  final today = _dayOf(days, now);
  if (today == null) return null;
  for (final key in PrayerKey.values) {
    final at = today.dateTimeOf(key);
    if (at != null && at.isAfter(now)) {
      return NextPrayer(key: key, time: today.timeOf(key), scheduledAt: at);
    }
  }
  final tomorrow = _dayOf(days, DateTime(now.year, now.month, now.day + 1));
  final at = tomorrow?.dateTimeOf(PrayerKey.imsak);
  if (tomorrow == null || at == null) return null;
  return NextPrayer(
    key: PrayerKey.imsak,
    time: tomorrow.imsak,
    scheduledAt: at,
  );
}

/// docs/01_PRD.md §5.6: last marker of [today] at or before [now]; `null`
/// before imsak or without data.
PrayerKey? currentPrayer(DailyPrayerTimes? today, DateTime now) {
  if (today == null) return null;
  PrayerKey? current;
  for (final key in PrayerKey.values) {
    final at = today.dateTimeOf(key);
    if (at != null && !at.isAfter(now)) current = key;
  }
  return current;
}

/// Time left until [next]; negative once it has passed.
Duration countdown(NextPrayer next, DateTime now) =>
    next.scheduledAt.difference(now);

/// `"HH : MM : SS"`, hours unbounded; a negative duration shows zero.
String formatCountdown(Duration remaining) {
  final value = remaining.isNegative ? Duration.zero : remaining;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(value.inHours)} : ${two(value.inMinutes % 60)} : '
      '${two(value.inSeconds % 60)}';
}

/// docs/01_PRD.md §5.6: `min(⌈(next − now) / 60 s⌉, 1440)`.
int persistentDurationMinutes(NextPrayer next, DateTime now) {
  final seconds = countdown(next, now).inSeconds;
  final minutes = (seconds / 60).ceil();
  return minutes > 1440 ? 1440 : minutes;
}
