import '../../../core/hive/models/horaires_jour_model.dart';
import '../domain/daily_prayer_times.dart';
import '../domain/prayer_schedule_rules.dart';

/// Placeholder for a missing time: rejected by validation (`00:00`).
const String _missingTime = '00:00';

String _text(Map<String, dynamic> row, String key, String fallback) {
  final value = row[key];
  return value is String ? value : fallback;
}

/// Decodes one proxy row. Missing or non-text fields become values that
/// `isScheduleValidForMonth` rejects, so a malformed month is never cached.
DailyPrayerTimes decodeDiyanetDay(Map<String, dynamic> row) => DailyPrayerTimes(
  date: parseDiyanetDate(_text(row, 'date', '')),
  dateHijri: _text(row, 'date_hijri', ''),
  imsak: _text(row, 'imsak', _missingTime),
  gunes: _text(row, 'gunes', _missingTime),
  ogle: _text(row, 'ogle', _missingTime),
  ikindi: _text(row, 'ikindi', _missingTime),
  aksam: _text(row, 'aksam', _missingTime),
  yatsi: _text(row, 'yatsi', _missingTime),
);

/// Hive model (typeId 1) → domain.
DailyPrayerTimes dailyTimesFromModel(HorairesJourModel model) =>
    DailyPrayerTimes(
      date: model.date,
      dateHijri: model.dateHijri,
      imsak: model.imsak,
      gunes: model.gunes,
      ogle: model.ogle,
      ikindi: model.ikindi,
      aksam: model.aksam,
      yatsi: model.yatsi,
    );

/// Domain → Hive model (typeId 1); field order and names are unchanged.
HorairesJourModel dailyTimesToModel(DailyPrayerTimes day) => HorairesJourModel()
  ..date = day.date
  ..dateHijri = day.dateHijri
  ..imsak = day.imsak
  ..gunes = day.gunes
  ..ogle = day.ogle
  ..ikindi = day.ikindi
  ..aksam = day.aksam
  ..yatsi = day.yatsi;
