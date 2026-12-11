import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/prayer_schedule_validator.dart';
import 'package:namaz_vakti/core/hive/models/horaires_jour_model.dart';

void main() {
  group('monthly prayer schedule validation', () {
    List<HorairesJourModel> completeJulySchedule() =>
        List.generate(31, (index) {
          final day = index + 1;
          return HorairesJourModel.fromJson({
            'date': '$day Temmuz 2026',
            'imsak': '03:48',
            'gunes': '05:48',
            'ogle': '13:15',
            'ikindi': '17:05',
            'aksam': '20:31',
            'yatsi': '22:20',
          });
        });

    test('accepts a complete month with valid prayer times', () {
      expect(
        isPrayerScheduleValidForMonth(completeJulySchedule(), '2026-07'),
        isTrue,
      );
    });

    test('rejects an incomplete month so it cannot replace the cache', () {
      final schedule = completeJulySchedule()..removeLast();
      expect(isPrayerScheduleValidForMonth(schedule, '2026-07'), isFalse);
    });

    test('rejects missing or malformed prayer times', () {
      final missingTime = completeJulySchedule();
      missingTime[10].imsak = '00:00';
      expect(isPrayerScheduleValidForMonth(missingTime, '2026-07'), isFalse);

      final malformedTime = completeJulySchedule();
      malformedTime[10].yatsi = '25:90';
      expect(isPrayerScheduleValidForMonth(malformedTime, '2026-07'), isFalse);
    });

    test('rejects a schedule belonging to another month', () {
      expect(
        isPrayerScheduleValidForMonth(completeJulySchedule(), '2026-08'),
        isFalse,
      );
    });

    test('deduplicates a month and keeps next month first day', () {
      final july = completeJulySchedule();
      final duplicate = HorairesJourModel.fromJson({
        'date': '31 Temmuz 2026',
        'imsak': '03:49',
        'gunes': '05:49',
        'ogle': '13:15',
        'ikindi': '17:04',
        'aksam': '20:30',
        'yatsi': '22:18',
      });
      final augustFirst = HorairesJourModel.fromJson({
        'date': '1 Ağustos 2026',
        'imsak': '03:51',
        'gunes': '05:50',
        'ogle': '13:15',
        'ikindi': '17:04',
        'aksam': '20:29',
        'yatsi': '22:17',
      });

      final result = prayerScheduleForMonth([
        ...july,
        duplicate,
        augustFirst,
      ], '2026-07');

      expect(result, hasLength(32));
      expect(result[30].imsak, '03:49');
      expect(result.last.date, '2026-08-01');
    });

    test('keeps only complete months from a multi-month response', () {
      final partialAugust = [
        HorairesJourModel.fromJson({
          'date': '1 Ağustos 2026',
          'imsak': '03:51',
          'gunes': '05:50',
          'ogle': '13:15',
          'ikindi': '17:04',
          'aksam': '20:29',
          'yatsi': '22:17',
        }),
      ];

      final result = completePrayerSchedulesByMonth([
        ...completeJulySchedule(),
        ...partialAugust,
      ]);

      expect(result.keys, contains('2026-07'));
      expect(result.keys, isNot(contains('2026-08')));
    });
  });
}
