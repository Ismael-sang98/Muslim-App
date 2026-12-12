import 'package:timezone/timezone.dart' as tz;

/// Diyanet times are Istanbul wall-clock times (AGENTS.md §2 rule 1).
tz.Location get _istanbul => tz.getLocation('Europe/Istanbul');

/// The Istanbul wall-clock reading of [instant], as a naive [DateTime]
/// comparable with `DailyPrayerTimes.dateTimeOf`.
DateTime istanbulWallClock(DateTime instant) {
  final local = tz.TZDateTime.from(instant, _istanbul);
  return DateTime(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
  );
}

/// The absolute instant of the Istanbul wall-clock time [wall].
tz.TZDateTime istanbulInstant(DateTime wall) => tz.TZDateTime(
  _istanbul,
  wall.year,
  wall.month,
  wall.day,
  wall.hour,
  wall.minute,
  wall.second,
);
