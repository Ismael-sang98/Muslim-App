import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/notification_service.dart';
import '../../../core/time/clock.dart';
import '../domain/daily_prayer_times.dart';
import '../domain/prayer_clock.dart';
import '../domain/prayer_data_state.dart';
import '../domain/prayer_key.dart';
import 'prayer_data_notifier.dart';

export '../../../core/time/clock.dart' show currentTimeProvider;
export 'prayer_data_notifier.dart';

/// Prayer data per district id (docs/03 §2.1).
final prayerDataProvider =
    NotifierProvider.family<PrayerDataNotifier, PrayerDataState, String>(
      PrayerDataNotifier.new,
    );

/// Today's times of the district, or `null` without data.
final todayPrayerTimesProvider = Provider.family<DailyPrayerTimes?, String>((
  ref,
  districtId,
) {
  final state = ref.watch(prayerDataProvider(districtId));
  if (state is! PrayerDataLoaded) return null;
  return state.schedule.dayFor(ref.watch(currentTimeProvider));
});

/// docs/01 §5.6 next marker, or `null`.
final nextPrayerProvider = Provider.family<NextPrayer?, String>((
  ref,
  districtId,
) {
  final state = ref.watch(prayerDataProvider(districtId));
  if (state is! PrayerDataLoaded) return null;
  return nextPrayer(state.schedule.days, ref.watch(currentTimeProvider));
});

/// The marker right after the next one (ADR 0005 §6), possibly tomorrow's;
/// `null` when the cached range ends before it.
final followingPrayerProvider = Provider.family<NextPrayer?, String>((
  ref,
  districtId,
) {
  final next = ref.watch(nextPrayerProvider(districtId));
  final state = ref.watch(prayerDataProvider(districtId));
  if (next == null || state is! PrayerDataLoaded) return null;
  return nextPrayer(state.schedule.days, next.scheduledAt);
});

/// docs/01 §5.6 current marker, or `null` before imsak.
final currentPrayerProvider = Provider.family<PrayerKey?, String>((
  ref,
  districtId,
) {
  final today = ref.watch(todayPrayerTimesProvider(districtId));
  return currentPrayer(today, ref.watch(currentTimeProvider));
});

/// Whether exact alarms are allowed (Android 12+), re-read on resume.
final exactAlarmGrantedProvider = FutureProvider<bool>(
  (ref) => ref.read(notificationGatewayProvider).canScheduleExactAlarms(),
);
