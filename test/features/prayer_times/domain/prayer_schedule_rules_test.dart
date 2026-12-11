import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_schedule_rules.dart';

import '../../../helpers/builders.dart';
import '../../../helpers/fake_clock.dart';

void main() {
  group('parseDiyanetDate (PRD §5.3)', () {
    test('normalizes a Turkish date', () {
      expect(parseDiyanetDate('13 Haziran 2026 Cumartesi'), '2026-06-13');
      expect(parseDiyanetDate('1 Ağustos 2026'), '2026-08-01');
    });

    test('an unknown month becomes 01', () {
      expect(parseDiyanetDate('5 Foo 2026'), '2026-01-05');
    });

    test('an unreadable text is kept raw, then rejected', () {
      expect(parseDiyanetDate('garbage'), 'garbage');
      final days = [dayTimes('garbage'), ...monthDays('2026-07')];
      expect(
        isScheduleValidForMonth(
          days,
          '2026-07',
          referenceDate: DateTime(2026, 6, 1),
        ),
        isTrue,
        reason: 'an entry of another month does not affect July',
      );
    });
  });

  group('isScheduleValidForMonth (PRD §5.3)', () {
    test('reference 2026-12-11, 11→31 December complete ⇒ valid', () {
      expect(
        isScheduleValidForMonth(
          monthDays('2026-12', fromDay: 11),
          '2026-12',
          referenceDate: referenceNow,
        ),
        isTrue,
      );
    });

    test('reference 2026-12-11, 11→30 December ⇒ invalid (31 missing)', () {
      final days = monthDays('2026-12', fromDay: 11)..removeLast();
      expect(
        isScheduleValidForMonth(days, '2026-12', referenceDate: referenceNow),
        isFalse,
      );
    });

    test('a future month must be complete from day 1', () {
      expect(
        isScheduleValidForMonth(
          monthDays('2027-01', fromDay: 2),
          '2027-01',
          referenceDate: referenceNow,
        ),
        isFalse,
      );
    });

    test('rejects 00:00, out-of-range and malformed times', () {
      for (final bad in ['00:00', '24:00', '12:60', '7:05', '']) {
        final days = monthDays('2026-07');
        days[10] = dayTimes(days[10].date, yatsi: bad);
        expect(
          isScheduleValidForMonth(
            days,
            '2026-07',
            referenceDate: DateTime(2026, 6, 1),
          ),
          isFalse,
          reason: bad,
        );
      }
    });

    test('rejects a malformed month key and another month', () {
      final july = monthDays('2026-07');
      final ref = DateTime(2026, 6, 1);
      expect(
        isScheduleValidForMonth(july, '2026-13', referenceDate: ref),
        isFalse,
      );
      expect(isScheduleValidForMonth(july, 'x', referenceDate: ref), isFalse);
      expect(
        isScheduleValidForMonth(july, '2026-08', referenceDate: ref),
        isFalse,
      );
    });
  });

  group('scheduleForMonth', () {
    test('deduplicates (last wins), sorts and keeps next month 1st', () {
      final result = scheduleForMonth([
        dayTimes('2026-08-01', imsak: '03:51'),
        ...monthDays('2026-07').reversed,
        dayTimes('2026-07-31', imsak: '03:49'),
        dayTimes('2026-08-02'),
      ], '2026-07');
      expect(result, hasLength(32));
      expect(result[30].imsak, '03:49');
      expect(result.last.date, '2026-08-01');
      expect(result.first.date, '2026-07-01');
    });

    test('a December keeps 1 January of the next year', () {
      final result = scheduleForMonth([
        ...monthDays('2026-12'),
        dayTimes('2027-01-01'),
      ], '2026-12');
      expect(result.last.date, '2027-01-01');
    });

    test('malformed key gives an empty list', () {
      expect(scheduleForMonth(monthDays('2026-07'), '2026'), isEmpty);
    });
  });

  group('completeSchedulesByMonth', () {
    test('a month with only its 1st day is ignored (not persisted)', () {
      final result = completeSchedulesByMonth([
        ...monthDays('2026-12', fromDay: 11),
        dayTimes('2027-01-01'),
      ], referenceDate: referenceNow);
      expect(result.keys, ['2026-12']);
      expect(result['2026-12']!.last.date, '2027-01-01');
    });
  });

  test('monthKeyOf / dateKeyOf pad to two digits', () {
    expect(monthKeyOf(DateTime(2026, 3, 9)), '2026-03');
    expect(dateKeyOf(DateTime(2026, 3, 9)), '2026-03-09');
  });
}
