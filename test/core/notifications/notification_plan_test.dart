import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/notifications/notification_plan.dart';
import 'package:namaz_vakti/core/utils/localized_names.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';

import '../../helpers/builders.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final ogleName = prayerName(l10n, 'ogle');
  final allOn = {for (final key in PrayerKey.values) key.id: true};

  group('notificationId (docs/01 §5.1)', () {
    test('2026-12-11 ogle → 2721120 reminder, 2721121 at time', () {
      final day = DateTime(2026, 12, 11);
      expect(
        notificationId(day, PrayerKey.ogle, NotificationKind.reminder),
        2721120,
      );
      expect(
        notificationId(day, PrayerKey.ogle, NotificationKind.atTime),
        2721121,
      );
    });

    test('ids never collide over a year nor with the persistent id', () {
      final ids = <int>{};
      for (
        var d = DateTime(2026);
        d.year == 2026;
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        for (final prayer in PrayerKey.values) {
          for (final kind in NotificationKind.values) {
            expect(ids.add(notificationId(d, prayer, kind)), isTrue);
          }
        }
      }
      expect(ids, isNot(contains(persistentNotificationId)));
    });
  });

  group('mergeScheduleDays', () {
    test('dedups by date (last wins) and sorts', () {
      final later = dayTimes('2026-12-02', ogle: '12:00');
      final merged = mergeScheduleDays([
        [dayTimes('2026-12-03'), dayTimes('2026-12-02')],
        [later, dayTimes('2026-12-01')],
      ]);
      expect(merged.map((d) => d.date), [
        '2026-12-01',
        '2026-12-02',
        '2026-12-03',
      ]);
      expect(merged[1], later);
    });
  });

  group('buildNotificationPlan', () {
    final now = DateTime(2026, 12, 11, 12);

    List<PlannedNotification> plan({
      Map<String, bool>? enabled,
      int reminder = 10,
      DateTime? at,
      List<String> dates = const ['2026-12-11'],
    }) => buildNotificationPlan(
      days: [for (final date in dates) dayTimes(date)],
      enabled: enabled ?? allOn,
      reminderMinutes: reminder,
      now: at ?? now,
      l10n: l10n,
    );

    test('past times are ignored, future ones get reminder + alert', () {
      final result = plan();
      // 12:00: ogle 13:04, ikindi, aksam, yatsi remain → 4 × 2.
      expect(result, hasLength(8));
      expect(result.first.prayer, PrayerKey.ogle);
      expect(result.first.kind, NotificationKind.reminder);
      expect(result.first.at, DateTime(2026, 12, 11, 12, 54));
      expect(result.first.id, 2721120);
      expect(result[1].at, DateTime(2026, 12, 11, 13, 4));
      expect(result[1].id, 2721121);
    });

    test('a reminder already past still leaves the at-time alert', () {
      final result = plan(at: DateTime(2026, 12, 11, 13));
      final ogle = result.where((n) => n.prayer == PrayerKey.ogle);
      expect(ogle.map((n) => n.kind), [NotificationKind.atTime]);
    });

    for (final minutes in [10, 20, 30]) {
      test('reminder delay $minutes min', () {
        final reminder = plan(reminder: minutes).first;
        expect(
          reminder.at,
          DateTime(2026, 12, 11, 13, 4).subtract(Duration(minutes: minutes)),
        );
        expect(reminder.body, l10n.notifReminderBody(ogleName, minutes));
      });
    }

    test('disabled prayers produce nothing', () {
      final result = plan(enabled: {...allOn, PrayerKey.ogle.id: false});
      expect(result.where((n) => n.prayer == PrayerKey.ogle), isEmpty);
      expect(result, hasLength(6));
    });

    test('localized texts', () {
      final [reminder, atTime, ...] = plan();
      expect(reminder.title, l10n.notifReminderTitle(ogleName));
      expect(atTime.title, l10n.notifAtTimeTitle(ogleName));
      expect(atTime.body, l10n.notifAtTimeBody(ogleName));
    });

    test('DEF-02: the 30-day window crosses the end of the month', () {
      final dates = [
        for (
          var d = DateTime(2026, 12, 30);
          d.isBefore(DateTime(2027, 2, 5));
          d = DateTime(d.year, d.month, d.day + 1)
        )
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
      ];
      final start = DateTime(2026, 12, 30, 20);
      final result = plan(dates: dates, at: start);
      expect(result.any((n) => n.at.year == 2027 && n.at.day == 2), isTrue);
      expect(result.last.at.isBefore(start.add(notificationWindow)), isTrue);
      expect(result.length, lessThanOrEqualTo(360));
      expect(result.map((n) => n.id).toSet(), hasLength(result.length));
    });

    test('≤ 360 alarms over a long cache', () {
      final dates = [
        for (var i = 0; i < 90; i++)
          () {
            final d = DateTime(2026, 12, 1 + i);
            return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
          }(),
      ];
      final result = plan(dates: dates, at: DateTime(2026, 12, 1));
      expect(result, hasLength(360));
    });

    test('invalid days are skipped', () {
      final result = buildNotificationPlan(
        days: [
          dayTimes('2026-12-12', ogle: '25:99'),
          dayTimes('bad'),
        ],
        enabled: allOn,
        reminderMinutes: 10,
        now: now,
        l10n: l10n,
      );
      expect(result, isEmpty);
    });
  });

  group('persistent notification', () {
    test('entries keep today\'s passed prayers, ignore the toggles and '
        'stay in the window (ADR 0007)', () {
      final entries = buildPersistentEntries(
        days: [
          dayTimes('2026-12-10'),
          dayTimes('2026-12-11'),
          dayTimes('2026-12-12'),
        ],
        now: DateTime(2026, 12, 11, 12),
        l10n: l10n,
      );
      expect(entries, hasLength(6 + 6));
      expect(entries.first.at, DateTime(2026, 12, 11, 6, 43));
      final next = entries.firstWhere(
        (entry) => entry.at.isAfter(DateTime(2026, 12, 11, 12)),
      );
      expect(next.at, DateTime(2026, 12, 11, 13, 4));
      expect(next.title, l10n.persistentEntryTitle(l10n.ogle, '13:04'));
      expect(next.title, isNot(contains('🕌')));
    });

    test('fallback body rounds minutes up and appends the city', () {
      final body = persistentFallbackBody(
        next: DateTime(2026, 12, 11, 13, 4),
        now: DateTime(2026, 12, 11, 11, 59, 30),
        city: ' Muş ',
        l10n: l10n,
      );
      expect(
        body,
        l10n.persistentBodyWithCity(
          l10n.persistentTimeRemaining(
            l10n.persistentDurationHoursMinutes(1, 5),
          ),
          'Muş',
        ),
      );
    });

    test('fallback body without city, under one hour, capped at 24 h', () {
      final now = DateTime(2026, 12, 11, 12);
      expect(
        persistentFallbackBody(
          next: DateTime(2026, 12, 11, 12, 9),
          now: now,
          city: '',
          l10n: l10n,
        ),
        l10n.persistentTimeRemaining(l10n.persistentDurationMinutes(9)),
      );
      expect(
        persistentFallbackBody(
          next: DateTime(2026, 12, 13),
          now: now,
          city: '',
          l10n: l10n,
        ),
        l10n.persistentTimeRemaining(
          l10n.persistentDurationHoursMinutes(24, 0),
        ),
      );
    });
  });
}
