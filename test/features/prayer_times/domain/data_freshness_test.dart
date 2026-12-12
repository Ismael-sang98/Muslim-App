import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/prayer_times/domain/data_freshness.dart';
import 'package:namaz_vakti/features/prayer_times/domain/monthly_prayer_schedule.dart';

import '../../../helpers/builders.dart';

void main() {
  final cachedAt = DateTime(2026, 12, 10, 8);

  test('DEF-13: 30 h old cache is aging (not "offline")', () {
    // PRD §5.4 example: cachedAt 2026-12-10 08:00, now 2026-12-11 14:00.
    expect(
      freshnessOf(cachedAt, DateTime(2026, 12, 11, 14)),
      DataFreshness.aging,
    );
  });

  test('boundaries: < 24 h fresh, 24 h aging, 48 h stale', () {
    final at = cachedAt.add;
    expect(
      freshnessOf(cachedAt, at(const Duration(hours: 23, minutes: 59))),
      DataFreshness.fresh,
    );
    expect(
      freshnessOf(cachedAt, at(const Duration(hours: 24))),
      DataFreshness.aging,
    );
    expect(
      freshnessOf(cachedAt, at(const Duration(hours: 47, minutes: 59))),
      DataFreshness.aging,
    );
    expect(
      freshnessOf(cachedAt, at(const Duration(hours: 48))),
      DataFreshness.stale,
    );
  });

  test('MonthlyPrayerSchedule.dayFor and equality', () {
    final a = MonthlyPrayerSchedule(
      monthKey: '2026-12',
      days: monthDays('2026-12'),
      cachedAt: cachedAt,
    );
    final b = MonthlyPrayerSchedule(
      monthKey: '2026-12',
      days: monthDays('2026-12'),
      cachedAt: cachedAt,
    );
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a.dayFor(DateTime(2026, 12, 5, 23))!.date, '2026-12-05');
    expect(a.dayFor(DateTime(2027, 1, 5)), isNull);
  });
}
