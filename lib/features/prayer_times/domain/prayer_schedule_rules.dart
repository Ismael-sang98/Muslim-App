import 'daily_prayer_times.dart';

final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

const Map<String, String> _turkishMonths = {
  'Ocak': '01',
  'Şubat': '02',
  'Mart': '03',
  'Nisan': '04',
  'Mayıs': '05',
  'Haziran': '06',
  'Temmuz': '07',
  'Ağustos': '08',
  'Eylül': '09',
  'Ekim': '10',
  'Kasım': '11',
  'Aralık': '12',
};

String _two(int value) => value.toString().padLeft(2, '0');

/// `YYYY-MM` of [date].
String monthKeyOf(DateTime date) => '${date.year}-${_two(date.month)}';

/// `YYYY-MM-DD` of [date].
String dateKeyOf(DateTime date) =>
    '${date.year}-${_two(date.month)}-${_two(date.day)}';

/// Normalizes a Diyanet date such as `"13 Haziran 2026 Cumartesi"` into
/// `"2026-06-13"` (docs/01_PRD.md §5.3). An unknown month becomes `"01"`; a
/// text with fewer than three words is returned unchanged, so validation
/// later rejects it.
String parseDiyanetDate(String apiDate) {
  final parts = apiDate.split(' ');
  if (parts.length < 3) return apiDate;
  final day = parts[0].padLeft(2, '0');
  final month = _turkishMonths[parts[1]] ?? '01';
  return '${parts[2]}-$month-$day';
}

/// `(year, month)` of a `YYYY-MM` key, or `null` when malformed.
(int, int)? _parseMonthKey(String monthKey) {
  final parts = monthKey.split('-');
  if (parts.length != 2) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  if (year == null || month == null || month < 1 || month > 12) return null;
  return (year, month);
}

/// The entries of [monthKey] plus the first day of the next month,
/// deduplicated by date (the last one wins) and sorted by date.
List<DailyPrayerTimes> scheduleForMonth(
  List<DailyPrayerTimes> days,
  String monthKey,
) {
  final parsed = _parseMonthKey(monthKey);
  if (parsed == null) return const [];
  final (year, month) = parsed;
  final nextMonthFirstDay = dateKeyOf(DateTime(year, month + 1));
  final byDate = <String, DailyPrayerTimes>{};
  for (final day in days) {
    if (day.date.startsWith('$monthKey-') || day.date == nextMonthFirstDay) {
      byDate[day.date] = day;
    }
  }
  return byDate.values.toList()..sort((a, b) => a.date.compareTo(b.date));
}

/// docs/01_PRD.md §5.3: every entry of [monthKey] is well formed and every
/// required day is present. For the month of [referenceDate], days before
/// it are not required (the proxy only returns data from today onwards).
bool isScheduleValidForMonth(
  List<DailyPrayerTimes> days,
  String monthKey, {
  required DateTime referenceDate,
}) {
  final parsed = _parseMonthKey(monthKey);
  if (parsed == null) return false;
  final (year, month) = parsed;
  final isReferenceMonth =
      referenceDate.year == year && referenceDate.month == month;
  final firstRequiredDay = isReferenceMonth ? referenceDate.day : 1;
  final lastDay = DateTime(year, month + 1, 0).day;

  final presentDates = <String>{};
  for (final day in days) {
    if (!day.date.startsWith('$monthKey-')) continue;
    if (!_datePattern.hasMatch(day.date) || !day.hasValidTimes) return false;
    presentDates.add(day.date);
  }
  for (var d = firstRequiredDay; d <= lastDay; d++) {
    if (!presentDates.contains('$monthKey-${_two(d)}')) return false;
  }
  return true;
}

/// Splits a multi-month proxy response into complete monthly schedules.
/// Partial months are dropped so they can never overwrite a valid cache
/// (INV-03).
Map<String, List<DailyPrayerTimes>> completeSchedulesByMonth(
  List<DailyPrayerTimes> days, {
  required DateTime referenceDate,
}) {
  final monthKeys = <String>{};
  for (final day in days) {
    final match = _datePattern.firstMatch(day.date);
    if (match != null) monthKeys.add('${match.group(1)}-${match.group(2)}');
  }
  final result = <String, List<DailyPrayerTimes>>{};
  for (final monthKey in monthKeys.toList()..sort()) {
    final schedule = scheduleForMonth(days, monthKey);
    if (isScheduleValidForMonth(
      schedule,
      monthKey,
      referenceDate: referenceDate,
    )) {
      result[monthKey] = schedule;
    }
  }
  return result;
}
