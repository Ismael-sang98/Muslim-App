import 'dart:convert';

import 'package:home_widget/home_widget.dart';
import '../hive/hive_service.dart';
import '../hive/models/horaires_jour_model.dart';
import '../hive/models/prayer_cache_model.dart';
import '../../features/prayer_times/data/prayer_times_mapper.dart';
import '../../features/prayer_times/domain/prayer_schedule_rules.dart';

/// One prayer row pushed to the widgets.
typedef WidgetPrayer = ({String key, String name, String time});

/// Pushes prayer data to the native Android home-screen widgets.
///
/// The validated monthly schedule is stored as well as today's display data.
/// Native widgets can therefore select the correct day and next prayer without
/// waking Flutter.
class HomeWidgetService {
  static const String _nextPrayerWidget = 'NextPrayerWidgetProvider';
  static const String _prayerTimesWidget = 'PrayerTimesWidgetProvider';

  static Future<void> update({
    required List<WidgetPrayer> prayers,
    required String label,
    required String cityId,
    required String city,
    required String date,
    required String languageCode,
    required List<HorairesJourModel> schedule,
  }) async {
    try {
      final currentMonth = PrayerCacheModel.currentMoisAnnee();
      final byDate = <String, HorairesJourModel>{};
      for (final cache in HiveService.getCachesForCity(cityId)) {
        if (cache.moisAnnee.compareTo(currentMonth) < 0 ||
            !isScheduleValidForMonth(
              cache.horairesMensuels.map(dailyTimesFromModel).toList(),
              cache.moisAnnee,
              referenceDate: DateTime.now(),
            )) {
          continue;
        }
        for (final day in cache.horairesMensuels) {
          byDate[day.date] = day;
        }
      }
      // The currently displayed schedule wins over older persisted entries.
      for (final day in schedule) {
        byDate[day.date] = day;
      }
      final widgetSchedule = byDate.values.toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      await HomeWidget.saveWidgetData<String>('next_label', label);
      await HomeWidget.saveWidgetData<String>('city', city);
      await HomeWidget.saveWidgetData<String>('date', date);
      await HomeWidget.saveWidgetData<String>('language_code', languageCode);
      await HomeWidget.saveWidgetData<String>(
        'prayer_schedule_json',
        jsonEncode([
          for (final day in widgetSchedule)
            {
              'date': day.date,
              for (final key in HorairesJourModel.prayerKeys)
                key: day.timeForPrayer(key),
            },
        ]),
      );
      for (final p in prayers) {
        await HomeWidget.saveWidgetData<String>('p_${p.key}_name', p.name);
        await HomeWidget.saveWidgetData<String>('p_${p.key}_time', p.time);
      }
      await HomeWidget.updateWidget(androidName: _nextPrayerWidget);
      await HomeWidget.updateWidget(androidName: _prayerTimesWidget);
    } catch (_) {
      // Widget not added / plugin unavailable — ignore silently.
    }
  }
}
