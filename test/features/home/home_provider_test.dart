import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/hive/models/horaires_jour_model.dart';
import 'package:namaz_vakti/features/home/home_provider.dart';

void main() {
  group('prayer schedule rollover', () {
    final schedules = [
      HorairesJourModel.fromJson({
        'date': '30 Temmuz 2026 Perşembe',
        'imsak': '03:48',
        'gunes': '05:48',
        'ogle': '13:15',
        'ikindi': '17:05',
        'aksam': '20:31',
        'yatsi': '22:20',
      }),
      HorairesJourModel.fromJson({
        'date': '31 Temmuz 2026 Cuma',
        'imsak': '03:50',
        'gunes': '05:49',
        'ogle': '13:15',
        'ikindi': '17:04',
        'aksam': '20:30',
        'yatsi': '22:18',
      }),
    ];

    test('after yatsi uses the real imsak time from tomorrow', () {
      final next = nextPrayerFromSchedule(
        schedules,
        DateTime(2026, 7, 30, 22, 21),
      );

      expect(next?.prayerKey, 'imsak');
      expect(next?.timeString, '03:50');
      expect(next?.scheduledAt, DateTime(2026, 7, 31, 3, 50));
    });

    test('after midnight selects the new day schedule', () {
      final next = nextPrayerFromSchedule(
        schedules,
        DateTime(2026, 7, 31, 0, 1),
      );

      expect(next?.prayerKey, 'imsak');
      expect(next?.timeString, '03:50');
      expect(
        prayerScheduleForDate(schedules, DateTime(2026, 7, 31))?.date,
        '2026-07-31',
      );
    });

    test('returns no fabricated next prayer when tomorrow is unavailable', () {
      final next = nextPrayerFromSchedule([
        schedules.first,
      ], DateTime(2026, 7, 30, 22, 21));

      expect(next, isNull);
    });
  });
}
