import 'package:namaz_vakti/core/hive/models/horaires_jour_model.dart';
import 'package:namaz_vakti/core/hive/models/settings_model.dart';
import 'package:namaz_vakti/features/prayer_times/domain/daily_prayer_times.dart';

/// One day of prayer times with valid defaults. [date] is `YYYY-MM-DD`.
HorairesJourModel dailyTimes(
  String date, {
  String dateHijri = '',
  String imsak = '06:43',
  String gunes = '08:15',
  String ogle = '13:04',
  String ikindi = '15:23',
  String aksam = '17:44',
  String yatsi = '19:10',
}) => HorairesJourModel()
  ..date = date
  ..dateHijri = dateHijri
  ..imsak = imsak
  ..gunes = gunes
  ..ogle = ogle
  ..ikindi = ikindi
  ..aksam = aksam
  ..yatsi = yatsi;

/// Every day of [monthKey] (`YYYY-MM`) from [fromDay] to the end of the month.
List<HorairesJourModel> monthSchedule(String monthKey, {int fromDay = 1}) {
  final parts = monthKey.split('-');
  final year = int.parse(parts[0]);
  final month = int.parse(parts[1]);
  final lastDay = DateTime(year, month + 1, 0).day;
  return [
    for (var day = fromDay; day <= lastDay; day++)
      dailyTimes('$monthKey-${day.toString().padLeft(2, '0')}'),
  ];
}

/// Domain day of prayer times with valid defaults. [date] is `YYYY-MM-DD`.
DailyPrayerTimes dayTimes(
  String date, {
  String dateHijri = '',
  String imsak = '06:43',
  String gunes = '08:15',
  String ogle = '13:04',
  String ikindi = '15:23',
  String aksam = '17:44',
  String yatsi = '19:10',
}) => DailyPrayerTimes(
  date: date,
  dateHijri: dateHijri,
  imsak: imsak,
  gunes: gunes,
  ogle: ogle,
  ikindi: ikindi,
  aksam: aksam,
  yatsi: yatsi,
);

/// Domain days of [monthKey] (`YYYY-MM`) from [fromDay] to the end.
List<DailyPrayerTimes> monthDays(String monthKey, {int fromDay = 1}) {
  final parts = monthKey.split('-');
  final lastDay = DateTime(int.parse(parts[0]), int.parse(parts[1]) + 1, 0).day;
  return [
    for (var day = fromDay; day <= lastDay; day++)
      dayTimes('$monthKey-${day.toString().padLeft(2, '0')}'),
  ];
}

/// User settings with valid defaults (district 9541, Turkish).
SettingsModel settings({
  String villeId = '9541',
  String villeNom = 'İstanbul',
  String langue = 'tr',
  String themeMode = 'system',
  int minutesAvantRappel = 10,
  Map<String, bool>? notifications,
}) {
  final model = SettingsModel.defaults()
    ..villeId = villeId
    ..villeNom = villeNom
    ..langue = langue
    ..hadithLangue = langue
    ..themeMode = themeMode
    ..minutesAvantRappel = minutesAvantRappel;
  if (notifications != null) {
    model.notificationsRaw = Map<dynamic, dynamic>.of(notifications);
  }
  return model;
}
