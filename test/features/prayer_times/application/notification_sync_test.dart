import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/notifications/notification_scheduler.dart';
import 'package:namaz_vakti/core/platform/persistent_notification_channel.dart';
import 'package:namaz_vakti/features/prayer_times/application/notification_sync.dart';
import 'package:namaz_vakti/features/prayer_times/domain/daily_prayer_times.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';
import 'package:timezone/data/latest.dart' as tz;

import '../../../helpers/builders.dart';
import '../../../helpers/fake_channels.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(tz.initializeTimeZones);

  late FakeNotificationGateway gateway;
  late FakePersistentChannel native;
  late NotificationInputs inputs;
  late List<DailyPrayerTimes> cache;
  final now = DateTime(2026, 12, 11, 12);

  NotificationSync sync() => NotificationSync(
    gateway: gateway,
    persistent: const PersistentNotificationChannel(),
    inputs: () => inputs,
    days: (_, _) => cache,
    now: () => now,
  );

  setUp(() {
    gateway = FakeNotificationGateway();
    native = FakePersistentChannel()..install();
    cache = [dayTimes('2026-12-11'), dayTimes('2026-12-12')];
    inputs = (
      districtId: '9541',
      city: 'Muş',
      language: 'fr',
      enabled: {for (final key in PrayerKey.values) key.id: true},
      reminderMinutes: 10,
    );
  });
  tearDown(() => native.uninstall());

  test('full run: localized channels, cancelAll, plan, native sync', () async {
    await sync().run(ScheduleScope.full);
    expect(gateway.channelsLocale, 'fr');
    expect(gateway.log.take(2), ['channels', 'cancelAll']);
    expect(gateway.scheduled, hasLength((4 + 6) * 2));
    expect(gateway.modes.every((m) => m), isTrue);
    final call = native.calls.single;
    expect(call.method, 'sync');
    final args = call.arguments as Map<Object?, Object?>;
    expect(args['city'], 'Muş');
    // Today's 2 passed prayers feed the native day timeline (ADR 0007).
    final entries = args['entries']! as List<Object?>;
    expect(entries, hasLength(2 + 10));
    // İmsak 06:43 Istanbul (UTC+3) = 03:43 UTC; Öğle 13:04 = 10:04 UTC.
    final first = entries.first! as Map;
    expect(
      first['scheduledAtMillis'],
      DateTime.utc(2026, 12, 11, 3, 43).millisecondsSinceEpoch,
    );
    final next = entries[2]! as Map;
    expect(
      next['scheduledAtMillis'],
      DateTime.utc(2026, 12, 11, 10, 4).millisecondsSinceEpoch,
    );
  });

  test('DEF-08: channels renamed in the app language, same ids', () async {
    for (final language in ['tr', 'en', 'fr']) {
      inputs = (
        districtId: inputs.districtId,
        city: inputs.city,
        language: language,
        enabled: inputs.enabled,
        reminderMinutes: 10,
      );
      await sync().run(ScheduleScope.persistentOnly);
      expect(gateway.channelsLocale, language);
    }
    final names = {
      for (final l in ['tr', 'en', 'fr'])
        lookupAppLocalizations(Locale(l)).prayerChannelName,
    };
    expect(names, hasLength(3));
  });

  test('inexact mode without the exact-alarm permission', () async {
    gateway.exact = false;
    await sync().run(ScheduleScope.full);
    expect(gateway.modes.any((m) => m), isFalse);
  });

  test('persistent-only run does not touch the alarms', () async {
    await sync().run(ScheduleScope.persistentOnly);
    expect(gateway.log, ['channels']);
    expect(native.calls.single.method, 'sync');
  });

  test('channel failure falls back on the Flutter notification', () async {
    native.fail = true;
    await sync().run(ScheduleScope.persistentOnly);
    expect(gateway.persistent?.title, contains('13:04'));
    expect(gateway.persistent?.body, contains('Muş'));
  });

  test('TX-05: empty cache cancels everything and clears', () async {
    cache = [];
    await sync().run(ScheduleScope.full);
    expect(gateway.log, ['channels', 'cancelAll']);
    expect(gateway.scheduled, isEmpty);
    expect(native.calls.single.method, 'clear');
  });

  test('only passed prayers left: the native countdown is cleared', () async {
    // Every prayer of today is before 12:00 and no later day is cached.
    cache = [
      dayTimes(
        '2026-12-11',
        imsak: '05:00',
        gunes: '06:00',
        ogle: '07:00',
        ikindi: '08:00',
        aksam: '09:00',
        yatsi: '10:00',
      ),
    ];
    await sync().run(ScheduleScope.persistentOnly);
    expect(native.calls.single.method, 'clear');
  });

  test('clear failure cancels the Flutter persistent notification', () async {
    cache = [];
    native.fail = true;
    await sync().run(ScheduleScope.persistentOnly);
    expect(gateway.log, ['channels', 'cancelPersistent']);
  });

  test('no district: nothing planned', () async {
    inputs = (
      districtId: '',
      city: '',
      language: 'tr',
      enabled: inputs.enabled,
      reminderMinutes: 10,
    );
    await sync().run(ScheduleScope.full);
    expect(gateway.scheduled, isEmpty);
    expect(native.calls.single.method, 'clear');
  });
}
