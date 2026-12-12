import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/monthly_prayer_schedule.dart';
import 'notification_sync.dart';

/// Side effects of a schedule becoming visible (docs/03 §2.1, INV-07):
/// first render of a cache and network success replan the notifications.
class PrayerEffects {
  const PrayerEffects(this._ref);

  final Ref _ref;

  /// Replans the notifications through the serialised scheduler (TX-03).
  /// The plan reads every cached month `≥` the current one (TX-04), not only
  /// [schedule].
  void scheduleLoaded(MonthlyPrayerSchedule schedule) {
    unawaited(_ref.read(notificationSchedulerProvider).request());
  }
}

final prayerEffectsProvider = Provider<PrayerEffects>(PrayerEffects.new);

/// `true` each time a network interface becomes available.
final connectivityAvailableProvider = Provider<Stream<bool>>(
  (_) => Connectivity().onConnectivityChanged.map(
    (results) => results.any((result) => result != ConnectivityResult.none),
  ),
);
