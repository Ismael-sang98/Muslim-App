import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_service.dart';
import '../../settings/settings_provider.dart';
import '../data/prayer_times_mapper.dart';
import '../domain/monthly_prayer_schedule.dart';

/// Side effects of a schedule becoming visible (docs/03 §2.1: TX-03).
/// Slice 4 replaces the body with `NotificationScheduler.request`.
class PrayerEffects {
  const PrayerEffects(this._ref);

  final Ref _ref;

  /// Reschedules the prayer notifications from [schedule].
  void scheduleLoaded(MonthlyPrayerSchedule schedule) {
    final settings = _ref.read(settingsProvider);
    unawaited(
      NotificationService.scheduleMonthlyPrayers(
        horaires: schedule.days.map(dailyTimesToModel).toList(),
        notificationsActives: settings.notificationsActives,
        minutesAvantRappel: settings.minutesAvantRappel,
      ),
    );
  }
}

final prayerEffectsProvider = Provider<PrayerEffects>(PrayerEffects.new);

/// `true` each time a network interface becomes available.
final connectivityAvailableProvider = Provider<Stream<bool>>(
  (_) => Connectivity().onConnectivityChanged.map(
    (results) => results.any((result) => result != ConnectivityResult.none),
  ),
);
