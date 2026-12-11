import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api/prayer_api_service.dart';
import '../../core/api/app_exception.dart';
import '../../core/hive/hive_service.dart';
import '../../core/hive/models/horaires_jour_model.dart';
import '../../core/hive/models/prayer_cache_model.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/utils/prayer_schedule_validator.dart';
import '../settings/settings_provider.dart';

// ─── Data freshness ───────────────────────────────────────────────────────────

enum DataFreshness { fresh, offline, stale }

// ─── Reactive clock ───────────────────────────────────────────────────────────────────────

class _CurrentTimeNotifier extends StateNotifier<DateTime> {
  Timer? _timer;

  _CurrentTimeNotifier() : super(DateTime.now()) {
    _timer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => state = DateTime.now(),
    );
  }

  void refresh() => state = DateTime.now();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Shared clock for all prayer-derived providers. Besides keeping the current
/// prayer fresh, it makes a day/month rollover observable without reopening
/// the app.
final currentTimeProvider =
    StateNotifierProvider<_CurrentTimeNotifier, DateTime>(
      (_) => _CurrentTimeNotifier(),
    );

// ─── Prayer state ─────────────────────────────────────────────────────────────

sealed class PrayerDataState {}

class PrayerDataLoading extends PrayerDataState {}

class PrayerDataLoaded extends PrayerDataState {
  final List<HorairesJourModel> horaires;
  final DataFreshness freshness;

  PrayerDataLoaded(this.horaires, this.freshness);
}

class PrayerDataError extends PrayerDataState {
  final String message;
  final bool hasCache;

  PrayerDataError(this.message, {this.hasCache = false});
}

// ─── Next prayer info ─────────────────────────────────────────────────────────

class NextPrayerInfo {
  final String prayerKey;
  final String timeString;
  final DateTime scheduledAt;

  const NextPrayerInfo({
    required this.prayerKey,
    required this.timeString,
    required this.scheduledAt,
  });

  Duration get remaining => scheduledAt.difference(DateTime.now());
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class PrayerDataNotifier extends StateNotifier<PrayerDataState> {
  final PrayerApiService _api;
  final String _villeId;
  final Ref _ref;
  late final StreamSubscription<List<ConnectivityResult>> _connectivitySub;
  Timer? _automaticRetryTimer;
  DateTime? _displayedCacheAt;
  bool _networkRequestInFlight = false;
  bool _disposed = false;

  PrayerDataNotifier(this._api, this._villeId, this._ref)
    : super(PrayerDataLoading()) {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      if (_disposed) return;
      final connectionAvailable = results.any(
        (result) => result != ConnectivityResult.none,
      );
      if (!connectionAvailable) return;

      final current = state;
      final needsNetworkData =
          (current is PrayerDataError && current.message == 'no_data') ||
          (current is PrayerDataLoaded &&
              current.freshness != DataFreshness.fresh);
      if (needsNetworkData) {
        unawaited(_loadData(forceNetwork: true));
      }
    });
    unawaited(_loadData());
  }

  Future<void> _loadData({bool forceNetwork = false}) async {
    if (_villeId.isEmpty) {
      // Localized in the UI (see _buildError).
      state = PrayerDataError('no_city');
      return;
    }

    final moisAnnee = PrayerCacheModel.currentMoisAnnee();
    final cached = _getValidCache(moisAnnee);

    // Always render a valid cache immediately. A stale cache remains fully
    // usable for its own month while a silent network refresh runs.
    if (cached != null) {
      final freshness = cached.isFresh
          ? DataFreshness.fresh
          : cached.isStale
          ? DataFreshness.stale
          : DataFreshness.offline;
      final current = state;
      final cacheAlreadyVisible =
          current is PrayerDataLoaded && _displayedCacheAt == cached.cachedAt;
      if (!cacheAlreadyVisible) {
        state = PrayerDataLoaded(cached.horairesMensuels, freshness);
        _displayedCacheAt = cached.cachedAt;
        _scheduleNotifications(cached.horairesMensuels);
      }

      if (cached.isFresh && !forceNetwork) return;
    }

    if (_networkRequestInFlight) return;
    _networkRequestInFlight = true;

    try {
      final raw = await _api.fetchMonthlyPrayers(_villeId);
      final parsedSchedule = raw.map(HorairesJourModel.fromJson).toList();
      final monthlySchedules = completePrayerSchedulesByMonth(parsedSchedule);
      final horaires = monthlySchedules[moisAnnee];
      if (horaires == null) {
        throw const ApiException(AppErrorCode.prayerInvalidPayload);
      }

      final cachedAt = DateTime.now();

      // A local write failure must not hide valid data just received from the
      // API. The next launch will simply try the network again.
      for (final entry in monthlySchedules.entries) {
        final newCache = PrayerCacheModel()
          ..moisAnnee = entry.key
          ..villeId = _villeId
          ..horairesMensuels = entry.value
          ..cachedAt = cachedAt;
        try {
          await HiveService.saveCache(newCache);
        } catch (_) {}
      }

      if (_disposed) return;
      _automaticRetryTimer?.cancel();
      state = PrayerDataLoaded(horaires, DataFreshness.fresh);
      _displayedCacheAt = cachedAt;
      _scheduleNotifications(horaires);
    } on AppException {
      if (_disposed) return;
      if (cached == null) {
        state = PrayerDataError('no_data');
      }
      _scheduleAutomaticRetry();
    } catch (_) {
      if (_disposed) return;
      if (cached == null) {
        state = PrayerDataError('no_data');
      }
      _scheduleAutomaticRetry();
    } finally {
      _networkRequestInFlight = false;
    }
  }

  PrayerCacheModel? _getValidCache(String moisAnnee) {
    try {
      final cached = HiveService.getCache(_villeId, moisAnnee);
      final monthlySchedule = cached == null
          ? const <HorairesJourModel>[]
          : prayerScheduleForMonth(cached.horairesMensuels, moisAnnee);
      if (cached == null ||
          cached.villeId != _villeId ||
          cached.moisAnnee != moisAnnee ||
          !isPrayerScheduleValidForMonth(monthlySchedule, moisAnnee)) {
        return null;
      }
      return PrayerCacheModel()
        ..moisAnnee = cached.moisAnnee
        ..villeId = cached.villeId
        ..horairesMensuels = monthlySchedule
        ..cachedAt = cached.cachedAt;
    } catch (_) {
      return null;
    }
  }

  void _scheduleNotifications(List<HorairesJourModel> horaires) {
    final settings = _ref.read(settingsProvider);
    unawaited(
      NotificationService.scheduleMonthlyPrayers(
        horaires: horaires,
        notificationsActives: settings.notificationsActives,
        minutesAvantRappel: settings.minutesAvantRappel,
      ),
    );
  }

  void _scheduleAutomaticRetry() {
    _automaticRetryTimer?.cancel();
    _automaticRetryTimer = Timer(const Duration(minutes: 5), () {
      if (!_disposed) unawaited(_loadData(forceNetwork: true));
    });
  }

  Future<void> refresh() => _loadData(forceNetwork: true);

  Future<void> refreshIfNeeded() => _loadData();

  @override
  void dispose() {
    _disposed = true;
    _automaticRetryTimer?.cancel();
    unawaited(_connectivitySub.cancel());
    super.dispose();
  }
}

// ─── Provider family by villeId ───────────────────────────────────────────────

final prayerDataProvider =
    StateNotifierProvider.family<PrayerDataNotifier, PrayerDataState, String>((
      ref,
      villeId,
    ) {
      // Recreate the notifier at a month boundary so the new month's cache/API
      // data and notifications are loaded even when the app stays open.
      ref.watch(currentTimeProvider.select((now) => (now.year, now.month)));
      return PrayerDataNotifier(
        ref.read(prayerApiServiceProvider),
        villeId,
        ref,
      );
    });

// ─── Derived providers ────────────────────────────────────────────────────────

String _dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

HorairesJourModel? prayerScheduleForDate(
  List<HorairesJourModel> horaires,
  DateTime date,
) {
  final key = _dateKey(date);
  for (final day in horaires) {
    if (day.date == key) return day;
  }
  return null;
}

NextPrayerInfo? nextPrayerFromSchedule(
  List<HorairesJourModel> horaires,
  DateTime now,
) {
  final today = prayerScheduleForDate(horaires, now);
  if (today == null) return null;

  final reference = DateTime(now.year, now.month, now.day);
  for (final key in HorairesJourModel.prayerKeys) {
    final prayerDateTime = today.timeAsDateTime(key, reference);
    if (prayerDateTime.isAfter(now)) {
      return NextPrayerInfo(
        prayerKey: key,
        timeString: today.timeForPrayer(key),
        scheduledAt: prayerDateTime,
      );
    }
  }

  final tomorrowDate = reference.add(const Duration(days: 1));
  final tomorrow = prayerScheduleForDate(horaires, tomorrowDate);
  if (tomorrow == null) return null;

  return NextPrayerInfo(
    prayerKey: 'imsak',
    timeString: tomorrow.imsak,
    scheduledAt: tomorrow.timeAsDateTime('imsak', tomorrowDate),
  );
}

String? currentPrayerFromSchedule(HorairesJourModel? today, DateTime now) {
  if (today == null) return null;

  final reference = DateTime(now.year, now.month, now.day);
  String? current;
  for (final key in HorairesJourModel.prayerKeys) {
    final prayerDateTime = today.timeAsDateTime(key, reference);
    if (!prayerDateTime.isAfter(now)) current = key;
  }
  return current;
}

final todayHorairesProvider = Provider.family<HorairesJourModel?, String>((
  ref,
  villeId,
) {
  final state = ref.watch(prayerDataProvider(villeId));
  if (state is! PrayerDataLoaded) return null;
  final now = ref.watch(currentTimeProvider);
  return prayerScheduleForDate(state.horaires, now);
});

final nextPrayerProvider = Provider.family<NextPrayerInfo?, String>((
  ref,
  villeId,
) {
  final state = ref.watch(prayerDataProvider(villeId));
  if (state is! PrayerDataLoaded) return null;
  final now = ref.watch(currentTimeProvider);
  return nextPrayerFromSchedule(state.horaires, now);
});

// Exact alarm permission check
final exactAlarmGrantedProvider = FutureProvider<bool>((ref) async {
  return NotificationService.canScheduleExactAlarms();
});

// Current active prayer (the one whose window we're currently in)
final currentPrayerProvider = Provider.family<String?, String>((ref, villeId) {
  final today = ref.watch(todayHorairesProvider(villeId));
  final now = ref.watch(currentTimeProvider);
  return currentPrayerFromSchedule(today, now);
});
