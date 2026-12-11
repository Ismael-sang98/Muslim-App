import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/hijri_converter.dart';

void main() {
  group('HijriConverter', () {
    test('start of Ramadan 2024 → 1 Ramazan 1445 (real Diyanet anchor)', () {
      expect(
        HijriConverter.toHijriString(DateTime(2024, 3, 11)),
        '1 Ramazan 1445',
      );
    });

    test('characterization: known dates', () {
      expect(
        HijriConverter.toHijriString(DateTime(2026, 7, 11)),
        '25 Muharrem 1448',
      );
      expect(
        HijriConverter.toHijriString(DateTime(2000, 1, 1)),
        '24 Ramazan 1420',
      );
    });

    test('output is always "<day> <month> <year>" with a valid month', () {
      const validMonths = {
        'Muharrem',
        'Safer',
        'Rebiülevvel',
        'Rebiülahir',
        'Cemaziyelevvel',
        'Cemaziyelahir',
        'Recep',
        'Şaban',
        'Ramazan',
        'Şevval',
        'Zilkade',
        'Zilhicce',
      };
      // Walk a full year of dates and assert structural invariants.
      var d = DateTime(2025, 1, 1);
      for (var i = 0; i < 366; i++) {
        final s = HijriConverter.toHijriString(d);
        final parts = s.split(' ');
        expect(parts.length, 3, reason: 'bad format for $d: "$s"');
        final day = int.parse(parts[0]);
        expect(day, inInclusiveRange(1, 30), reason: '$d → $s');
        expect(validMonths, contains(parts[1]), reason: '$d → $s');
        expect(int.parse(parts[2]), greaterThan(1400));
        d = d.add(const Duration(days: 1));
      }
    });

    test('consecutive days never jump by more than one Hijri day', () {
      var d = DateTime(2025, 6, 1);
      int? prevDay;
      for (var i = 0; i < 90; i++) {
        final day = int.parse(HijriConverter.toHijriString(d).split(' ')[0]);
        if (prevDay != null) {
          final sameOrNext = day == prevDay + 1;
          final wrapped = day == 1; // new month
          expect(
            sameOrNext || wrapped,
            isTrue,
            reason: 'jump $prevDay → $day at $d',
          );
        }
        prevDay = day;
        d = d.add(const Duration(days: 1));
      }
    });
  });
}
