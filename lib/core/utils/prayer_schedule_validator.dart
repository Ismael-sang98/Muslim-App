import '../hive/models/horaires_jour_model.dart';

final RegExp _timePattern = RegExp(r'^(\d{2}):(\d{2})$');
final RegExp _datePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Deduplicates the entries for [monthKey], sorts them by date and keeps the
/// first day of the next month when available. That extra day lets the app
/// display the next imsak after yatsi on the final day of a month.
List<HorairesJourModel> prayerScheduleForMonth(
  List<HorairesJourModel> schedule,
  String monthKey,
) {
  final monthParts = monthKey.split('-');
  if (monthParts.length != 2) return const [];

  final year = int.tryParse(monthParts[0]);
  final month = int.tryParse(monthParts[1]);
  if (year == null || month == null || month < 1 || month > 12) {
    return const [];
  }

  final nextMonth = DateTime(year, month + 1);
  final nextMonthFirstDay =
      '${nextMonth.year}-${nextMonth.month.toString().padLeft(2, '0')}-01';
  final byDate = <String, HorairesJourModel>{};

  for (final day in schedule) {
    if (day.date.startsWith('$monthKey-') || day.date == nextMonthFirstDay) {
      byDate[day.date] = day;
    }
  }

  final result = byDate.values.toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  return result;
}

/// Splits a multi-month API response into complete monthly schedules. Partial
/// months are ignored so they cannot overwrite a valid local cache.
Map<String, List<HorairesJourModel>> completePrayerSchedulesByMonth(
  List<HorairesJourModel> schedule,
) {
  final monthKeys = <String>{};
  for (final day in schedule) {
    final match = _datePattern.firstMatch(day.date);
    if (match != null) {
      monthKeys.add('${match.group(1)}-${match.group(2)}');
    }
  }

  final result = <String, List<HorairesJourModel>>{};
  for (final monthKey in monthKeys) {
    final monthlySchedule = prayerScheduleForMonth(schedule, monthKey);
    if (isPrayerScheduleValidForMonth(monthlySchedule, monthKey)) {
      result[monthKey] = monthlySchedule;
    }
  }
  return result;
}

/// Checks that [schedule] contains one usable entry for every required day of
/// [monthKey] (`YYYY-MM`). Invalid API responses and damaged cache entries must
/// never replace a previously valid monthly schedule.
///
/// The Diyanet API only returns data starting from today, so the **current
/// month** will always be missing its past days. Pass [referenceDate] (or let
/// it default to [DateTime.now()]) to relax the check: for the current month
/// only days from [referenceDate] to the end of the month are required; for
/// any other (future) month every day must be present.
bool isPrayerScheduleValidForMonth(
  List<HorairesJourModel> schedule,
  String monthKey, {
  DateTime? referenceDate,
}) {
  final monthParts = monthKey.split('-');
  if (monthParts.length != 2) return false;

  final year = int.tryParse(monthParts[0]);
  final month = int.tryParse(monthParts[1]);
  if (year == null || month == null || month < 1 || month > 12) return false;

  final now = referenceDate ?? DateTime.now();
  final isCurrentMonth = now.year == year && now.month == month;

  // For the current month the API omits past days, so only require the days
  // from today onwards. For any other month all days must be present.
  final firstRequiredDay = isCurrentMonth ? now.day : 1;
  final expectedDays = DateTime(year, month + 1, 0).day;

  final validDates = <String>{};

  for (final day in schedule) {
    if (!day.date.startsWith('$monthKey-')) continue;
    if (_datePattern.firstMatch(day.date) == null) return false;
    if (!_hasValidPrayerTimes(day)) return false;
    validDates.add(day.date);
  }

  for (var day = firstRequiredDay; day <= expectedDays; day++) {
    final date = '$monthKey-${day.toString().padLeft(2, '0')}';
    if (!validDates.contains(date)) return false;
  }
  return true;
}

bool _hasValidPrayerTimes(HorairesJourModel day) {
  for (final prayerKey in HorairesJourModel.prayerKeys) {
    final match = _timePattern.firstMatch(day.timeForPrayer(prayerKey));
    if (match == null) return false;

    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59 || hour == 0 && minute == 0) return false;
  }
  return true;
}
