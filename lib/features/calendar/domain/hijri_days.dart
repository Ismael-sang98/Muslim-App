import '../../../core/utils/hijri_converter.dart';
import '../../../core/utils/turkish_text.dart';
import '../../prayer_times/domain/daily_prayer_times.dart';

export '../../../core/utils/hijri_converter.dart' show HijriDate;

/// Farthest loaded day, in days, still used to align the calculation.
const int hijriAnchorReach = 45;

/// Largest shift tried between the calculation and Diyanet.
const int hijriMaxShift = 2;

final RegExp _diyanetPattern = RegExp(r'^\s*(\d{1,2})\s+(\S+)\s+(\d{3,4})\s*$');

/// Reads a Diyanet `dateHijri` such as "3 Recep 1448"; the month is
/// matched without Turkish letters nor case ("Rebiulevvel" = "Rebiülevvel").
/// `null` when unreadable.
HijriDate? parseDiyanetHijri(String text) {
  final match = _diyanetPattern.firstMatch(text);
  if (match == null) return null;
  final name = searchKey(match.group(2)!);
  final names = HijriConverter.monthNames;
  for (var i = 0; i < names.length; i++) {
    if (searchKey(names[i]) == name) {
      final day = int.parse(match.group(1)!);
      if (day < 1 || day > 30) return null;
      return HijriDate(int.parse(match.group(3)!), i + 1, day);
    }
  }
  return null;
}

/// Hijri date of every day of [month] (PRD §5.15): Diyanet where loaded,
/// otherwise the tabular calculation shifted to agree with the nearest
/// loaded day (within [hijriAnchorReach] days). Keyed by day of month.
Map<int, HijriDate> calendarHijriDays(
  List<DailyPrayerTimes> loaded,
  DateTime month,
) {
  final official = <DateTime, HijriDate>{
    for (final times in loaded)
      if ((times.day, parseDiyanetHijri(times.dateHijri)) case (
        final day?,
        final hijri?,
      ))
        day: hijri,
  };
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  return {
    for (var d = 1; d <= daysInMonth; d++)
      d: _hijriOf(DateTime(month.year, month.month, d), official),
  };
}

HijriDate _hijriOf(DateTime day, Map<DateTime, HijriDate> official) {
  final known = official[day];
  if (known != null) return known;
  DateTime? anchor;
  var distance = hijriAnchorReach + 1;
  for (final candidate in official.keys) {
    final gap = _daysBetween(candidate, day).abs();
    if (gap < distance) {
      distance = gap;
      anchor = candidate;
    }
  }
  return tabularHijri(
    _plusDays(day, anchor == null ? 0 : _shiftAt(anchor, official[anchor]!)),
  );
}

/// The k in [−hijriMaxShift, hijriMaxShift] with tabular(anchor + k) equal
/// to Diyanet's date, smallest first; 0 when none matches.
int _shiftAt(DateTime anchor, HijriDate diyanet) {
  for (var size = 0; size <= hijriMaxShift; size++) {
    for (final k in {size, -size}) {
      if (tabularHijri(_plusDays(anchor, k)) == diyanet) return k;
    }
  }
  return 0;
}

/// Calendar arithmetic in UTC so daylight-saving changes never skip a day.
DateTime _plusDays(DateTime day, int days) {
  final utc = DateTime.utc(day.year, day.month, day.day + days);
  return DateTime(utc.year, utc.month, utc.day);
}

int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// First and last Hijri dates of a month's days (the header's span).
({HijriDate first, HijriDate last}) hijriSpan(Map<int, HijriDate> days) => (
  first: days[days.keys.reduce((a, b) => a < b ? a : b)]!,
  last: days[days.keys.reduce((a, b) => a > b ? a : b)]!,
);
