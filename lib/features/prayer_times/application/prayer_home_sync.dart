import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_plan.dart';
import '../../../core/notifications/notification_scheduler.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/platform/home_widget_bridge.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/application/settings_notifier.dart';
import '../data/prayer_times_repository.dart';
import '../domain/prayer_data_state.dart';
import '../domain/prayer_schedule_rules.dart';
import 'notification_sync.dart';
import 'prayer_providers.dart';
import 'widget_sync.dart';

/// Keeps the native surfaces (home-screen widgets, persistent notification,
/// scheduled notifications) in step with the home screen (docs/01 M1 rule 9).
class PrayerHomeSync {
  const PrayerHomeSync(this._ref);

  final Ref _ref;

  /// App returned to the foreground (INV-07: every resume replans).
  void onResumed(String districtId) {
    _ref.read(currentTimeProvider.notifier).refresh();
    unawaited(
      _ref.read(prayerDataProvider(districtId).notifier).refreshIfNeeded(),
    );
    _ref.invalidate(exactAlarmGrantedProvider);
    unawaited(_ref.read(notificationSchedulerProvider).request());
    pushWidgets(districtId);
  }

  /// The next prayer changed: refresh widgets and the persistent notification.
  void onNextPrayerChanged(String districtId) {
    pushWidgets(districtId);
    unawaited(
      _ref
          .read(notificationSchedulerProvider)
          .request(ScheduleScope.persistentOnly),
    );
  }

  /// Opens the system screen that grants exact alarms (Android 12+).
  Future<void> requestExactAlarms() async {
    await _ref.read(notificationGatewayProvider).requestExactAlarmPermission();
    _ref.invalidate(exactAlarmGrantedProvider);
  }

  /// Pushes today's times and every cached day `≥` this month to the
  /// native widgets (TX-04).
  void pushWidgets(String districtId) {
    final state = _ref.read(prayerDataProvider(districtId));
    final today = _ref.read(todayPrayerTimesProvider(districtId));
    if (state is! PrayerDataLoaded || today == null) return;
    final settings = _ref.read(settingsProvider);
    final now = _ref.read(clockProvider)();
    final cached = _ref
        .read(prayerTimesRepositoryProvider)
        .readCachedMonthsFrom(districtId, monthKeyOf(now))
        .map((month) => month.days);
    // The displayed schedule wins over older persisted entries.
    final days = mergeScheduleDays([...cached, state.schedule.days]);
    unawaited(
      _ref
          .read(homeWidgetBridgeProvider)
          .push(
            buildWidgetData(
              today: today,
              days: days,
              city: settings.districtName,
              language: settings.language.name,
              now: now,
              l10n: lookupAppLocalizations(Locale(settings.language.name)),
            ),
          ),
    );
  }
}

final prayerHomeSyncProvider = Provider<PrayerHomeSync>(PrayerHomeSync.new);
