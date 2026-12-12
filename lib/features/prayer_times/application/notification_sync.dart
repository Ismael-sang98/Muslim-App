import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/log/app_log.dart';
import '../../../core/notifications/notification_plan.dart';
import '../../../core/notifications/notification_scheduler.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/platform/persistent_notification_channel.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/istanbul_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/application/settings_notifier.dart';
import '../data/prayer_times_repository.dart';
import '../domain/daily_prayer_times.dart';
import '../domain/prayer_schedule_rules.dart';

/// Settings that shape the plan, read when a run starts so that the latest
/// request always plans with the latest values (TX-03).
typedef NotificationInputs = ({
  String districtId,
  String city,
  String language,
  Map<String, bool> enabled,
  int reminderMinutes,
});

/// One planning run (docs/03 TX-03…TX-06): channels, then every alarm of
/// the next 30 days (full scope), then the persistent notification.
class NotificationSync {
  NotificationSync({
    required this._gateway,
    required this._persistent,
    required this._inputs,
    required this._days,
    required this._now,
  });

  final NotificationGateway _gateway;
  final PersistentNotificationChannel _persistent;
  final NotificationInputs Function() _inputs;
  final List<DailyPrayerTimes> Function(String, DateTime) _days;
  final DateTime Function() _now;

  Future<void> run(ScheduleScope scope) async {
    final input = _inputs();
    final now = _now();
    final l10n = lookupAppLocalizations(Locale(input.language));
    final days = input.districtId.isEmpty
        ? const <DailyPrayerTimes>[]
        : _days(input.districtId, now);
    await _gateway.ensureChannels(l10n);
    if (scope == ScheduleScope.full) {
      await _schedule(days, input, now, l10n);
    }
    await _syncPersistent(days, input, now, l10n);
  }

  Future<void> _schedule(
    List<DailyPrayerTimes> days,
    NotificationInputs input,
    DateTime now,
    AppLocalizations l10n,
  ) async {
    // TX-05: an empty cache still cancels the previous district's alarms.
    await _gateway.cancelAll();
    final plan = buildNotificationPlan(
      days: days,
      enabled: input.enabled,
      reminderMinutes: input.reminderMinutes,
      now: now,
      l10n: l10n,
    );
    if (plan.isEmpty) return;
    final exact = await _gateway.canScheduleExactAlarms();
    var failed = 0;
    for (final notification in plan) {
      try {
        await _gateway.schedule(notification, exact: exact, l10n: l10n);
      } on Object catch (error) {
        failed++;
        AppLog.w(
          'Alarm not scheduled',
          code: AppErrorCode.platformChannelFailed,
          error: error,
          name: 'NotificationSync',
        );
      }
    }
    AppLog.d(
      'Planned ${plan.length - failed}/${plan.length} alarms, exact: $exact',
      name: 'NotificationSync',
    );
  }

  /// Native countdown first, Flutter notification as the fallback
  /// (docs/01 M2 rules 6–7). Always runs after a full plan: `cancelAll`
  /// also removes the persistent notification.
  Future<void> _syncPersistent(
    List<DailyPrayerTimes> days,
    NotificationInputs input,
    DateTime now,
    AppLocalizations l10n,
  ) async {
    final entries = buildPersistentEntries(days: days, now: now, l10n: l10n);
    final upcoming = entries.where((entry) => entry.at.isAfter(now));
    if (upcoming.isEmpty) {
      try {
        await _persistent.clear();
      } on Object {
        await _gateway.cancelPersistent();
      }
      return;
    }
    try {
      await _persistent.sync(
        steps: [
          for (final entry in entries)
            (
              title: entry.title,
              scheduledAtMillis: istanbulInstant(
                entry.at,
              ).millisecondsSinceEpoch,
            ),
        ],
        city: input.city.trim(),
        channelName: l10n.persistentChannelName,
        channelDescription: l10n.persistentChannelDescription,
      );
    } on Object catch (error) {
      AppLog.w(
        'Native persistent notification unavailable; Flutter fallback',
        code: AppErrorCode.platformChannelFailed,
        error: error,
        name: 'NotificationSync',
      );
      final next = upcoming.first;
      await _gateway.showPersistent(
        title: next.title,
        body: persistentFallbackBody(
          next: next.at,
          now: now,
          city: input.city,
          l10n: l10n,
        ),
        l10n: l10n,
      );
    }
  }
}

/// The single, serialised entry point of every INV-07 trigger (TX-03).
final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  final sync = NotificationSync(
    gateway: ref.watch(notificationGatewayProvider),
    persistent: ref.watch(persistentNotificationChannelProvider),
    inputs: () {
      final settings = ref.read(settingsProvider);
      return (
        districtId: settings.districtId,
        city: settings.districtName,
        language: settings.language.name,
        enabled: settings.enabledPrayers,
        reminderMinutes: settings.reminderMinutes,
      );
    },
    days: (districtId, now) => mergeScheduleDays(
      ref
          .read(prayerTimesRepositoryProvider)
          .readCachedMonthsFrom(districtId, monthKeyOf(now))
          .map((month) => month.days),
    ),
    now: () => istanbulWallClock(ref.read(clockProvider)()),
  );
  return NotificationScheduler(sync.run);
});
