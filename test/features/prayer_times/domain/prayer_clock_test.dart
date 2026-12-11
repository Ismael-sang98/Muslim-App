import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/prayer_times/domain/daily_prayer_times.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_clock.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';

import '../../../helpers/builders.dart';

void main() {
  // PRD §5.6 example day: imsak 06:43 … ogle 13:05 … yatsi 19:42.
  final today = dayTimes('2026-12-11', ogle: '13:05', yatsi: '19:42');
  final tomorrow = dayTimes('2026-12-12');
  final days = [today, tomorrow];

  group('nextPrayer (PRD §5.6)', () {
    test('now 11:58:30, ogle 13:05 ⇒ countdown 01 : 06 : 30, 67 min', () {
      final now = DateTime(2026, 12, 11, 11, 58, 30);
      final next = nextPrayer(days, now)!;
      expect(next.key, PrayerKey.ogle);
      expect(next.time, '13:05');
      expect(formatCountdown(countdown(next, now)), '01 : 06 : 30');
      expect(persistentDurationMinutes(next, now), 67);
    });

    test('now 22:30 after yatsi ⇒ imsak J+1, countdown 08 : 13 : 00', () {
      final now = DateTime(2026, 12, 11, 22, 30);
      final next = nextPrayer(days, now)!;
      expect(next.key, PrayerKey.imsak);
      expect(next.scheduledAt, DateTime(2026, 12, 12, 6, 43));
      expect(formatCountdown(countdown(next, now)), '08 : 13 : 00');
    });

    test('after yatsi of the last day of a month uses 1st of next month', () {
      final next = nextPrayer([
        dayTimes('2026-07-31', yatsi: '22:18'),
        dayTimes('2026-08-01', imsak: '03:51'),
      ], DateTime(2026, 7, 31, 23))!;
      expect(next.time, '03:51');
      expect(next.scheduledAt, DateTime(2026, 8, 1, 3, 51));
    });

    test('tomorrow absent ⇒ null (never invented, INV-01)', () {
      expect(nextPrayer([today], DateTime(2026, 12, 11, 22, 30)), isNull);
    });

    test('today absent ⇒ null', () {
      expect(nextPrayer([tomorrow], DateTime(2026, 12, 11, 10)), isNull);
    });

    test('a marker exactly at now is not next', () {
      final next = nextPrayer(days, DateTime(2026, 12, 11, 13, 5))!;
      expect(next.key, PrayerKey.ikindi);
    });
  });

  group('currentPrayer (PRD §5.6)', () {
    test('null before imsak and without data', () {
      expect(currentPrayer(today, DateTime(2026, 12, 11, 5)), isNull);
      expect(currentPrayer(null, DateTime(2026, 12, 11, 12)), isNull);
    });

    test('last marker at or before now', () {
      expect(
        currentPrayer(today, DateTime(2026, 12, 11, 13, 5)),
        PrayerKey.ogle,
      );
      expect(currentPrayer(today, DateTime(2026, 12, 11, 23)), PrayerKey.yatsi);
    });
  });

  group('countdown formatting', () {
    test('hours are not bounded to 24', () {
      expect(
        formatCountdown(const Duration(hours: 30, seconds: 5)),
        '30 : 00 : 05',
      );
    });

    test('a negative duration shows zero', () {
      expect(formatCountdown(const Duration(seconds: -3)), '00 : 00 : 00');
    });

    test('persistent duration is capped at 1440 min', () {
      final next = NextPrayer(
        key: PrayerKey.imsak,
        time: '06:43',
        scheduledAt: DateTime(2026, 12, 13, 6, 43),
      );
      expect(persistentDurationMinutes(next, DateTime(2026, 12, 11)), 1440);
    });
  });

  group('DailyPrayerTimes', () {
    test('dateTimeOf is null for an unreadable date or time', () {
      expect(dayTimes('2026-12-1x').dateTimeOf(PrayerKey.imsak), isNull);
      expect(
        dayTimes('2026-12-11', imsak: '6:4').dateTimeOf(PrayerKey.imsak),
        isNull,
      );
    });

    test('value equality and PrayerKey ids', () {
      expect(dayTimes('2026-12-11'), dayTimes('2026-12-11'));
      expect(dayTimes('2026-12-11'), isNot(dayTimes('2026-12-12')));
      expect(PrayerKey.fromId('ikindi'), PrayerKey.ikindi);
      expect(PrayerKey.fromId('asr'), isNull);
      expect(PrayerKey.values.map((k) => k.id), [
        'imsak',
        'gunes',
        'ogle',
        'ikindi',
        'aksam',
        'yatsi',
      ]);
    });

    test('timeOf returns each published time', () {
      const day = DailyPrayerTimes(
        date: '2026-12-11',
        dateHijri: '',
        imsak: '01:01',
        gunes: '02:02',
        ogle: '03:03',
        ikindi: '04:04',
        aksam: '05:05',
        yatsi: '06:06',
      );
      expect(PrayerKey.values.map(day.timeOf), [
        '01:01',
        '02:02',
        '03:03',
        '04:04',
        '05:05',
        '06:06',
      ]);
    });
  });
}
