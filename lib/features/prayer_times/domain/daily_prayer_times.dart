import 'package:meta/meta.dart';

import 'prayer_key.dart';

final RegExp _timePattern = RegExp(r'^(\d{2}):(\d{2})$');
final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// The six Diyanet times (`HH:MM`, Turkish legal time) of one day for one
/// district (docs/GLOSSARY.md, legacy `HorairesJourModel`).
@immutable
class DailyPrayerTimes {
  const DailyPrayerTimes({
    required this.date,
    required this.dateHijri,
    required this.imsak,
    required this.gunes,
    required this.ogle,
    required this.ikindi,
    required this.aksam,
    required this.yatsi,
  });

  /// Gregorian date `YYYY-MM-DD` (or the raw API text when unreadable).
  final String date;

  /// Hijri date as published by Diyanet; may be empty.
  final String dateHijri;
  final String imsak;
  final String gunes;
  final String ogle;
  final String ikindi;
  final String aksam;
  final String yatsi;

  /// The `HH:MM` text of [key].
  String timeOf(PrayerKey key) => switch (key) {
    PrayerKey.imsak => imsak,
    PrayerKey.gunes => gunes,
    PrayerKey.ogle => ogle,
    PrayerKey.ikindi => ikindi,
    PrayerKey.aksam => aksam,
    PrayerKey.yatsi => yatsi,
  };

  /// The calendar day of [date], or `null` when it is not `YYYY-MM-DD`.
  DateTime? get day {
    final match = _datePattern.firstMatch(date);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  /// The instant of [key] on this day, or `null` when the date or the time
  /// is unreadable.
  DateTime? dateTimeOf(PrayerKey key) {
    final base = day;
    final match = _timePattern.firstMatch(timeOf(key));
    if (base == null || match == null) return null;
    return DateTime(
      base.year,
      base.month,
      base.day,
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
    );
  }

  /// True when every time is a real `HH:MM` (h ≤ 23, m ≤ 59, not `00:00`),
  /// as required by docs/01_PRD.md §5.3.
  bool get hasValidTimes {
    for (final key in PrayerKey.values) {
      final match = _timePattern.firstMatch(timeOf(key));
      if (match == null) return false;
      final hour = int.parse(match.group(1)!);
      final minute = int.parse(match.group(2)!);
      if (hour > 23 || minute > 59 || (hour == 0 && minute == 0)) return false;
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is DailyPrayerTimes &&
      other.date == date &&
      other.dateHijri == dateHijri &&
      other.imsak == imsak &&
      other.gunes == gunes &&
      other.ogle == ogle &&
      other.ikindi == ikindi &&
      other.aksam == aksam &&
      other.yatsi == yatsi;

  @override
  int get hashCode =>
      Object.hash(date, dateHijri, imsak, gunes, ogle, ikindi, aksam, yatsi);

  @override
  String toString() => 'DailyPrayerTimes($date)';
}
