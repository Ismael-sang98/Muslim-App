import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/calendar/domain/calendar_rules.dart';

import '../../../helpers/builders.dart';

void main() {
  group('calendarLayout (Monday first)', () {
    test('December 2026 starts on a Tuesday: one blank, 31 days', () {
      final layout = calendarLayout(DateTime(2026, 12));
      expect(layout.leadingBlanks, 1);
      expect(layout.daysInMonth, 31);
      expect(calendarDayAt(layout, 0), isNull);
      expect(calendarDayAt(layout, 1), 1);
      expect(calendarDayAt(layout, 31), 31);
      expect(calendarDayAt(layout, 32), isNull);
    });

    test('a month starting on Monday has no blank', () {
      final layout = calendarLayout(DateTime(2027, 2)); // 1 Feb 2027: Monday
      expect(layout.leadingBlanks, 0);
      expect(layout.daysInMonth, 28);
    });

    test('a month starting on Sunday has six blanks and fits 6 weeks', () {
      final layout = calendarLayout(DateTime(2026, 11)); // 1 Nov 2026: Sunday
      expect(layout.leadingBlanks, 6);
      expect(
        layout.leadingBlanks + layout.daysInMonth,
        lessThanOrEqualTo(calendarWeeks * calendarWeekdays),
      );
    });

    test('leap February', () {
      expect(calendarLayout(DateTime(2028, 2)).daysInMonth, 29);
    });
  });

  test('calendarMonthAt crosses years both ways', () {
    final now = DateTime(2026, 12, 11, 23, 59);
    expect(calendarMonthAt(now, 0), DateTime(2026, 12));
    expect(calendarMonthAt(now, 1), DateTime(2027));
    expect(calendarMonthAt(now, -12), DateTime(2025, 12));
    expect(calendarMonthAt(now, -calendarMonthRange), DateTime(1985, 4));
  });

  group('calendarDaysOf (PRD M7.2, DEF-11)', () {
    final days = [
      ...monthDays('2026-12', fromDay: 11),
      dayTimes('2027-01-01'),
      dayTimes('not-a-date'),
    ];

    test('only the loaded days of the month, by day number', () {
      final december = calendarDaysOf(days, DateTime(2026, 12));
      expect(december.keys, [for (var d = 11; d <= 31; d++) d]);
      expect(december[11]!.date, '2026-12-11');
      expect(december.containsKey(10), isFalse);
    });

    test('next month day kept apart; unreadable dates ignored', () {
      expect(calendarDaysOf(days, DateTime(2027)).keys, [1]);
      expect(calendarDaysOf(days, DateTime(2026, 11)), isEmpty);
    });
  });
}
