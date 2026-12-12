import 'dart:convert';

import '../../../core/utils/localized_names.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/daily_prayer_times.dart';
import '../domain/prayer_key.dart';

/// The `home_widget` payload (docs/02 §4.2, immutable keys). [days] is the
/// union of the cached months `≥` the current one (TX-04), so that the
/// native widgets roll over to the next day and month without Flutter.
Map<String, String> buildWidgetData({
  required DailyPrayerTimes today,
  required List<DailyPrayerTimes> days,
  required String city,
  required String language,
  required DateTime now,
  required AppLocalizations l10n,
}) => {
  'next_label': l10n.nextPrayer,
  'city': city,
  'date': '${now.day} ${localizedMonth(language, now.month)} ${now.year}',
  'language_code': language,
  'prayer_schedule_json': jsonEncode([
    for (final day in days)
      {
        'date': day.date,
        for (final key in PrayerKey.values) key.id: day.timeOf(key),
      },
  ]),
  for (final key in PrayerKey.values) ...{
    'p_${key.id}_name': prayerName(l10n, key.id),
    'p_${key.id}_time': today.timeOf(key),
  },
};
