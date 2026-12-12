import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/api/prayer_api_service.dart';
import '../../../core/hive/hive_service.dart';
import '../../../core/hive/models/prayer_cache_model.dart';
import '../../../core/log/app_log.dart';
import '../../../core/time/clock.dart';
import '../domain/monthly_prayer_schedule.dart';
import '../domain/prayer_schedule_rules.dart';
import 'prayer_times_mapper.dart';

/// Prayer times of a district: Hive `prayer_cache` (key
/// `"{districtId}_{YYYY-MM}"`, typeId 2) in front of the Diyanet proxy
/// (docs/02_TRD_SPECIFICATION_TECHNIQUE.md §5).
class PrayerTimesRepository {
  PrayerTimesRepository(this._api, this._box, this._clock);

  final PrayerApiService _api;
  final Box<PrayerCacheModel> Function() _box;
  final Clock _clock;

  /// The valid cached month, or `null` when absent, damaged or incomplete.
  MonthlyPrayerSchedule? readCachedMonth(String districtId, String monthKey) {
    final PrayerCacheModel? entry;
    try {
      entry = _box().get(PrayerCacheModel.keyFor(districtId, monthKey));
    } on Exception catch (error) {
      AppLog.w(
        'Unreadable prayer cache entry',
        name: 'PrayerTimes',
        code: AppErrorCode.hiveBoxUnreadable,
        error: error,
      );
      return null;
    }
    if (entry == null) return null;
    return _validated(entry, districtId, monthKey);
  }

  /// Valid cached months from [monthKey] onwards, sorted by month.
  List<MonthlyPrayerSchedule> readCachedMonthsFrom(
    String districtId,
    String monthKey,
  ) {
    final result = <MonthlyPrayerSchedule>[];
    for (final key in _box().keys.whereType<String>()) {
      final prefix = '${districtId}_';
      if (!key.startsWith(prefix)) continue;
      final month = key.substring(prefix.length);
      if (month.compareTo(monthKey) < 0) continue;
      final schedule = readCachedMonth(districtId, month);
      if (schedule != null) result.add(schedule);
    }
    return result..sort((a, b) => a.monthKey.compareTo(b.monthKey));
  }

  /// When [monthKey] was cached, or `null`.
  DateTime? cachedAt(String districtId, String monthKey) =>
      readCachedMonth(districtId, monthKey)?.cachedAt;

  /// TX-01: fetches the proxy, validates every month in memory and stores
  /// each complete one. A failed write is logged and does not cancel the
  /// others. Throws [AppException] (network or `PRAYER_INVALID_PAYLOAD` when
  /// no month is complete).
  Future<Map<String, MonthlyPrayerSchedule>> fetchAndCache(
    String districtId,
  ) async {
    final rows = await _api.fetchMonthlyPrayers(districtId);
    final now = _clock();
    final months = completeSchedulesByMonth(
      rows.map(decodeDiyanetDay).toList(),
      referenceDate: now,
    );
    if (months.isEmpty) {
      throw const ApiException(AppErrorCode.prayerInvalidPayload);
    }
    final result = <String, MonthlyPrayerSchedule>{};
    for (final MapEntry(key: monthKey, value: days) in months.entries) {
      result[monthKey] = MonthlyPrayerSchedule(
        monthKey: monthKey,
        days: days,
        cachedAt: now,
      );
      final model = PrayerCacheModel()
        ..moisAnnee = monthKey
        ..villeId = districtId
        ..horairesMensuels = days.map(dailyTimesToModel).toList()
        ..cachedAt = now;
      try {
        await _box().put(PrayerCacheModel.keyFor(districtId, monthKey), model);
      } on Exception catch (error) {
        AppLog.w(
          'Prayer cache write failed',
          name: 'PrayerTimes',
          code: AppErrorCode.hiveBoxUnreadable,
          error: error,
        );
      }
    }
    return result;
  }

  MonthlyPrayerSchedule? _validated(
    PrayerCacheModel entry,
    String districtId,
    String monthKey,
  ) {
    try {
      if (entry.villeId != districtId || entry.moisAnnee != monthKey) {
        return null;
      }
      final days = scheduleForMonth(
        entry.horairesMensuels.map(dailyTimesFromModel).toList(),
        monthKey,
      );
      if (!isScheduleValidForMonth(days, monthKey, referenceDate: _clock())) {
        return null;
      }
      return MonthlyPrayerSchedule(
        monthKey: monthKey,
        days: days,
        cachedAt: entry.cachedAt,
      );
    } on Error catch (error) {
      // A v2.7.2 entry with an unset `late` field must not crash the app.
      AppLog.w(
        'Damaged prayer cache entry',
        name: 'PrayerTimes',
        code: AppErrorCode.hiveBoxUnreadable,
        error: error,
      );
      return null;
    }
  }
}

final prayerTimesRepositoryProvider = Provider<PrayerTimesRepository>(
  (ref) => PrayerTimesRepository(
    ref.watch(prayerApiServiceProvider),
    () => HiveService.cacheBox,
    ref.watch(clockProvider),
  ),
);
