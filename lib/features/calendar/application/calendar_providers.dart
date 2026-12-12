import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../prayer_times/application/prayer_providers.dart';
import '../../prayer_times/domain/daily_prayer_times.dart';
import '../../prayer_times/domain/prayer_data_state.dart';
import '../../settings/application/settings_notifier.dart';
import '../domain/calendar_rules.dart';

/// Days of the loaded monthly schedule of the saved district; empty while
/// loading or on error.
final calendarDataProvider = Provider<List<DailyPrayerTimes>>((ref) {
  final districtId = ref.watch(settingsProvider.select((s) => s.districtId));
  final state = ref.watch(prayerDataProvider(districtId));
  return state is PrayerDataLoaded ? state.schedule.days : const [];
});

/// Loaded days of one month (`DateTime(year, month)`), by day number;
/// computed once per month, not on every build.
final calendarMonthDaysProvider =
    Provider.family<Map<int, DailyPrayerTimes>, DateTime>(
      (ref, month) => calendarDaysOf(ref.watch(calendarDataProvider), month),
    );
