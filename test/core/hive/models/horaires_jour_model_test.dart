import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/hive/models/horaires_jour_model.dart';

void main() {
  group('HorairesJourModel', () {
    test('fromJson normalizes Turkish API date to YYYY-MM-DD', () {
      final m = HorairesJourModel.fromJson({
        'date': '11 Temmuz 2026 Cumartesi',
        'imsak': '03:20',
        'gunes': '05:15',
        'ogle': '13:15',
        'ikindi': '17:10',
        'aksam': '20:45',
        'yatsi': '22:30',
      });
      expect(m.date, '2026-07-11');
      expect(m.imsak, '03:20');
      expect(m.yatsi, '22:30');
    });

    test('fromJson pads single-digit days and maps every month', () {
      expect(
        HorairesJourModel.fromJson({'date': '3 Ocak 2025 Cuma'}).date,
        '2025-01-03',
      );
      expect(
        HorairesJourModel.fromJson({'date': '9 Aralık 2025 Salı'}).date,
        '2025-12-09',
      );
    });

    test(
      'fromJson falls back gracefully on malformed date / missing times',
      () {
        final m = HorairesJourModel.fromJson({'date': 'garbage'});
        expect(m.date, 'garbage');
        expect(m.imsak, '00:00'); // default when absent
      },
    );

    test(
      'timeForPrayer returns the right field and 00:00 for unknown keys',
      () {
        final m = HorairesJourModel.fromJson({
          'date': '11 Temmuz 2026',
          'ogle': '13:15',
        });
        expect(m.timeForPrayer('ogle'), '13:15');
        expect(m.timeForPrayer('unknown'), '00:00');
      },
    );

    test('timeAsDateTime combines the prayer time with the reference date', () {
      final m = HorairesJourModel.fromJson({
        'date': '11 Temmuz 2026',
        'ikindi': '17:05',
      });
      final dt = m.timeAsDateTime('ikindi', DateTime(2026, 7, 11));
      expect(dt, DateTime(2026, 7, 11, 17, 5));
    });

    test('prayerKeys are the canonical six in order', () {
      expect(HorairesJourModel.prayerKeys, [
        'imsak',
        'gunes',
        'ogle',
        'ikindi',
        'aksam',
        'yatsi',
      ]);
    });
  });
}
