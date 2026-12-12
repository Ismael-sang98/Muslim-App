import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/hijri_converter.dart';
import 'package:namaz_vakti/features/calendar/domain/hijri_days.dart';

import '../../../helpers/builders.dart';

void main() {
  group('parseDiyanetHijri', () {
    test('reads Diyanet spellings, with or without Turkish letters', () {
      expect(parseDiyanetHijri('3 Recep 1448'), const HijriDate(1448, 7, 3));
      expect(
        parseDiyanetHijri('1 Rebiulevvel 1448'),
        const HijriDate(1448, 3, 1),
      );
      expect(
        parseDiyanetHijri('1 Rebiülevvel 1448'),
        const HijriDate(1448, 3, 1),
      );
      expect(parseDiyanetHijri('29 Şaban 1447'), const HijriDate(1447, 8, 29));
      expect(parseDiyanetHijri('29 SABAN 1447'), const HijriDate(1447, 8, 29));
    });

    test('unreadable text ⇒ null', () {
      for (final text in [
        '',
        'Recep 1448',
        '3 Ocak 1448',
        '31 Recep 1448',
        'x',
      ]) {
        expect(parseDiyanetHijri(text), isNull, reason: text);
      }
    });
  });

  test('tabularHijri keeps the PRD §5.5 vectors', () {
    expect(tabularHijri(DateTime(2024, 3, 11)), const HijriDate(1445, 9, 1));
    expect(tabularHijri(DateTime(2026, 7, 11)), const HijriDate(1448, 1, 25));
    expect(tabularHijri(DateTime(2000)), const HijriDate(1420, 9, 24));
  });

  group('calendarHijriDays (PRD §5.15)', () {
    // Diyanet is one day ahead of the calculation: 11 Dec = 2 Recep.
    final loaded = [
      dayTimes('2026-12-11', dateHijri: '2 Recep 1448'),
      dayTimes('2026-12-12', dateHijri: '3 Recep 1448'),
      dayTimes('2026-12-13', dateHijri: 'unreadable'),
    ];

    test('loaded days use Diyanet; the others the shifted calculation', () {
      final december = calendarHijriDays(loaded, DateTime(2026, 12));
      expect(december, hasLength(31));
      expect(december[11], const HijriDate(1448, 7, 2));
      expect(december[10], const HijriDate(1448, 7, 1));
      expect(december[9], tabularHijri(DateTime(2026, 12, 10)));
      expect(december[13], const HijriDate(1448, 7, 4));
    });

    test('the month is continuous: no duplicate, no skipped day', () {
      final december = calendarHijriDays(loaded, DateTime(2026, 12));
      for (var d = 2; d <= 31; d++) {
        final previous = december[d - 1]!;
        final current = december[d]!;
        final next = current.day == 1
            ? current.month == (previous.month % 12) + 1
            : current.day == previous.day + 1 &&
                  current.month == previous.month;
        expect(next, isTrue, reason: 'day $d: $previous → $current');
      }
    });

    test('beyond 45 days of any loaded day: calculation alone', () {
      final march = calendarHijriDays(loaded, DateTime(2027, 3));
      expect(march[1], tabularHijri(DateTime(2027, 3)));
      final none = calendarHijriDays(const [], DateTime(2026, 12));
      expect(none[11], tabularHijri(DateTime(2026, 12, 11)));
    });

    test('hijriSpan gives the first and last dates of the month', () {
      final span = hijriSpan(calendarHijriDays(loaded, DateTime(2026, 12)));
      expect(span.first.month, 6);
      expect(span.last, const HijriDate(1448, 7, 22));
    });
  });
}
