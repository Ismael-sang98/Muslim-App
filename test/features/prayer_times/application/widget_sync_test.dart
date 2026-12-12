import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/prayer_times/application/widget_sync.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';

import '../../../helpers/builders.dart';

void main() {
  test('widget payload keeps the immutable home_widget keys', () {
    final l10n = lookupAppLocalizations(const Locale('tr'));
    final today = dayTimes('2026-12-31');
    final data = buildWidgetData(
      today: today,
      days: [
        today,
        dayTimes('2027-01-01', imsak: '06:50'),
      ],
      city: 'Muş',
      language: 'tr',
      now: DateTime(2026, 12, 31, 9),
      l10n: l10n,
    );
    expect(
      data.keys,
      containsAll([
        'next_label',
        'city',
        'date',
        'language_code',
        'prayer_schedule_json',
        for (final k in [
          'imsak',
          'gunes',
          'ogle',
          'ikindi',
          'aksam',
          'yatsi',
        ]) ...['p_${k}_name', 'p_${k}_time'],
      ]),
    );
    expect(data, hasLength(5 + 12));
    expect(data['p_ogle_time'], '13:04');
    expect(data['city'], 'Muş');
    final schedule = jsonDecode(data['prayer_schedule_json']!) as List<Object?>;
    expect(schedule, hasLength(2));
    expect((schedule.last! as Map)['imsak'], '06:50');
    expect((schedule.last! as Map)['date'], '2027-01-01');
  });
}
