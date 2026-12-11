import 'package:meta/meta.dart';

import 'data_freshness.dart';
import 'monthly_prayer_schedule.dart';

/// Why no schedule can be shown (docs/GLOSSARY.md `PrayerDataErrorReason`).
enum PrayerDataErrorReason {
  /// No district saved (`PRAYER_NO_CITY`).
  noCity,

  /// Neither a valid cache nor the network (`PRAYER_NO_DATA`).
  noData,
}

/// State of the prayer data of one district (docs/03_APPFLOW.md §2.1).
/// `Fetching` is not a separate state: a fetch runs behind [PrayerDataLoading]
/// (no cache) or behind [PrayerDataLoaded] (cache shown).
@immutable
sealed class PrayerDataState {
  const PrayerDataState();
}

final class PrayerDataLoading extends PrayerDataState {
  const PrayerDataLoading();
}

final class PrayerDataLoaded extends PrayerDataState {
  const PrayerDataLoaded({
    required this.schedule,
    required this.freshness,
    this.lastRequestFailed = false,
  });

  final MonthlyPrayerSchedule schedule;
  final DataFreshness freshness;

  /// True when the latest network refresh failed while this cache was shown
  /// (drives `OfflineBadge`, docs/05 §2).
  final bool lastRequestFailed;

  @override
  bool operator ==(Object other) =>
      other is PrayerDataLoaded &&
      other.schedule == schedule &&
      other.freshness == freshness &&
      other.lastRequestFailed == lastRequestFailed;

  @override
  int get hashCode => Object.hash(schedule, freshness, lastRequestFailed);
}

final class PrayerDataError extends PrayerDataState {
  const PrayerDataError(this.reason);

  final PrayerDataErrorReason reason;

  @override
  bool operator ==(Object other) =>
      other is PrayerDataError && other.reason == reason;

  @override
  int get hashCode => reason.hashCode;
}
