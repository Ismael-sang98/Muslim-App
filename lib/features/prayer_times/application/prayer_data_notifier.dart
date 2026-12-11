import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/log/app_log.dart';
import '../../../core/time/clock.dart';
import '../data/prayer_times_repository.dart';
import '../domain/data_freshness.dart';
import '../domain/prayer_data_state.dart';
import '../domain/prayer_schedule_rules.dart';
import 'prayer_effects.dart';

/// Prayer data of one district (docs/03_APPFLOW.md §2.1, docs/01 M1):
/// cache first, single-flight network refresh (TX-02), automatic retry after
/// 5 min, refresh on reconnection, rebuilt at each month change.
class PrayerDataNotifier extends FamilyNotifier<PrayerDataState, String> {
  static const Duration retryDelay = Duration(minutes: 5);

  /// Incremented on dispose/rebuild: async work started by an older build
  /// must not write state.
  int _generation = 0;
  Future<void>? _inFlight;
  Timer? _retryTimer;

  PrayerTimesRepository get _repository =>
      ref.read(prayerTimesRepositoryProvider);
  DateTime _now() => ref.read(clockProvider)();

  @override
  PrayerDataState build(String arg) {
    ref.watch(currentTimeProvider.select((now) => (now.year, now.month)));
    ref.onDispose(() {
      _generation++;
      _retryTimer?.cancel();
      _retryTimer = null;
      _inFlight = null;
    });
    if (arg.isEmpty) return const PrayerDataError(PrayerDataErrorReason.noCity);

    final subscription = ref
        .watch(connectivityAvailableProvider)
        .listen(_onConnectivity);
    ref.onDispose(() => unawaited(subscription.cancel()));

    final generation = _generation;
    final cached = _repository.readCachedMonth(arg, monthKeyOf(_now()));
    if (cached == null) {
      scheduleMicrotask(() {
        if (generation == _generation) unawaited(_fetch());
      });
      return const PrayerDataLoading();
    }
    final freshness = freshnessOf(cached.cachedAt, _now());
    scheduleMicrotask(() {
      if (generation != _generation) return;
      ref.read(prayerEffectsProvider).scheduleLoaded(cached);
      if (freshness != DataFreshness.fresh) unawaited(_fetch());
    });
    return PrayerDataLoaded(schedule: cached, freshness: freshness);
  }

  /// Pull-to-refresh: forced network reload.
  Future<void> refresh() => _fetch();

  /// App resumed: reloads only when the shown data is not fresh.
  Future<void> refreshIfNeeded() {
    final current = state;
    return switch (current) {
      PrayerDataError(reason: PrayerDataErrorReason.noCity) => Future.value(),
      PrayerDataLoaded(:final schedule)
          when freshnessOf(schedule.cachedAt, _now()) == DataFreshness.fresh =>
        Future.value(),
      _ => _fetch(),
    };
  }

  void _onConnectivity(bool available) {
    if (!available) return;
    final needsNetwork = switch (state) {
      PrayerDataError(reason: PrayerDataErrorReason.noData) => true,
      PrayerDataLoaded(:final freshness) => freshness != DataFreshness.fresh,
      PrayerDataError() || PrayerDataLoading() => false,
    };
    if (needsNetwork) unawaited(_fetch());
  }

  /// TX-02: a second call while a request runs reuses it.
  Future<void> _fetch() {
    final running = _inFlight;
    if (running != null) return running;
    final generation = _generation;
    final future = _runFetch(generation).whenComplete(() {
      if (generation == _generation) _inFlight = null;
    });
    _inFlight = future;
    return future;
  }

  Future<void> _runFetch(int generation) async {
    final monthKey = monthKeyOf(_now());
    try {
      final months = await _repository.fetchAndCache(arg);
      if (generation != _generation) return;
      final current = months[monthKey];
      if (current == null) {
        throw const ApiException(AppErrorCode.prayerInvalidPayload);
      }
      _retryTimer?.cancel();
      state = PrayerDataLoaded(
        schedule: current,
        freshness: DataFreshness.fresh,
      );
      ref.read(prayerEffectsProvider).scheduleLoaded(current);
    } on AppException catch (error) {
      if (generation != _generation) return;
      AppLog.w('Prayer refresh failed', name: 'PrayerTimes', code: error.code);
      _onFailure(generation);
    }
  }

  /// A valid cache is never removed from the screen by a network failure
  /// (forbidden `Loaded → Error_NoData`).
  void _onFailure(int generation) {
    final current = state;
    state = current is PrayerDataLoaded
        ? PrayerDataLoaded(
            schedule: current.schedule,
            freshness: current.freshness,
            lastRequestFailed: true,
          )
        : const PrayerDataError(PrayerDataErrorReason.noData);
    _retryTimer?.cancel();
    _retryTimer = Timer(retryDelay, () {
      if (generation == _generation) unawaited(_fetch());
    });
  }
}
