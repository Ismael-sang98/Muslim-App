import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/time/clock.dart';
import 'package:namaz_vakti/features/prayer_times/application/prayer_effects.dart';
import 'package:namaz_vakti/features/prayer_times/application/prayer_providers.dart';
import 'package:namaz_vakti/features/prayer_times/data/prayer_times_repository.dart';
import 'package:namaz_vakti/features/prayer_times/domain/data_freshness.dart';
import 'package:namaz_vakti/features/prayer_times/domain/monthly_prayer_schedule.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_data_state.dart';

import '../../../helpers/builders.dart';
import '../../../helpers/fake_clock.dart';

MonthlyPrayerSchedule _month(String key, DateTime cachedAt, {int from = 1}) =>
    MonthlyPrayerSchedule(
      monthKey: key,
      days: monthDays(key, fromDay: from),
      cachedAt: cachedAt,
    );

class _FakeRepository implements PrayerTimesRepository {
  final Map<String, MonthlyPrayerSchedule> cache = {};
  int fetchCount = 0;

  /// Next fetch outcome; a pending completer lets a test hold the request.
  Completer<Map<String, MonthlyPrayerSchedule>> next = Completer();

  @override
  MonthlyPrayerSchedule? readCachedMonth(String districtId, String monthKey) =>
      cache[monthKey];

  @override
  List<MonthlyPrayerSchedule> readCachedMonthsFrom(String d, String m) =>
      cache.values.where((s) => s.monthKey.compareTo(m) >= 0).toList();

  @override
  DateTime? cachedAt(String districtId, String monthKey) =>
      cache[monthKey]?.cachedAt;

  @override
  Future<Map<String, MonthlyPrayerSchedule>> fetchAndCache(String id) {
    fetchCount++;
    return next.future;
  }

  void succeedWith(MonthlyPrayerSchedule month) =>
      next.complete({month.monthKey: month});

  void failWith(AppErrorCode code) => next.completeError(ApiException(code));
}

class _RecordingEffects implements PrayerEffects {
  final List<MonthlyPrayerSchedule> scheduled = [];

  @override
  void scheduleLoaded(MonthlyPrayerSchedule schedule) =>
      scheduled.add(schedule);
}

void main() {
  late _FakeRepository repository;
  late _RecordingEffects effects;
  late FixedClock clock;
  late StreamController<bool> connectivity;
  late ProviderContainer container;

  setUp(() {
    repository = _FakeRepository();
    effects = _RecordingEffects();
    clock = FixedClock();
    connectivity = StreamController<bool>.broadcast();
    container = ProviderContainer(
      overrides: [
        prayerTimesRepositoryProvider.overrideWithValue(repository),
        prayerEffectsProvider.overrideWithValue(effects),
        clockProvider.overrideWithValue(clock.call),
        connectivityAvailableProvider.overrideWithValue(connectivity.stream),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await connectivity.close();
  });

  PrayerDataState read([String id = '9541']) =>
      container.read(prayerDataProvider(id));

  /// Keeps the provider alive and lets scheduled microtasks run.
  Future<void> start([String id = '9541']) async {
    container.listen(prayerDataProvider(id), (_, _) {});
    await pumpEventQueue();
  }

  test('Loading → Error_NoCity when no district is saved', () async {
    await start('');
    expect(read(''), const PrayerDataError(PrayerDataErrorReason.noCity));
    expect(repository.fetchCount, 0);
  });

  test(
    'Loading → Fetching → Loaded(fresh) without cache; TX-03 once',
    () async {
      await start();
      expect(read(), isA<PrayerDataLoading>());
      expect(repository.fetchCount, 1);
      repository.succeedWith(_month('2026-12', referenceNow, from: 11));
      await pumpEventQueue();
      final state = read() as PrayerDataLoaded;
      expect(state.freshness, DataFreshness.fresh);
      expect(effects.scheduled, hasLength(1));
    },
  );

  test(
    'fresh cache ⇒ Loaded immediately and no network call (M1 rule 3)',
    () async {
      repository.cache['2026-12'] = _month('2026-12', referenceNow, from: 11);
      await start();
      expect(read(), isA<PrayerDataLoaded>());
      expect(repository.fetchCount, 0);
      expect(effects.scheduled, hasLength(1));
    },
  );

  test('forbidden Loaded → Error_NoData: a failure keeps the cache, '
      'flagged for OfflineBadge', () async {
    final aging = clock().subtract(const Duration(hours: 30));
    repository.cache['2026-12'] = _month('2026-12', aging, from: 11);
    await start();
    expect((read() as PrayerDataLoaded).freshness, DataFreshness.aging);
    expect(repository.fetchCount, 1, reason: 'background refresh');
    repository.failWith(AppErrorCode.netOffline);
    await pumpEventQueue();
    final state = read() as PrayerDataLoaded;
    expect(state.lastRequestFailed, isTrue);
    expect(state.freshness, DataFreshness.aging);
  });

  test('Error_NoData → Loaded only through a new fetch (retry 5 min)', () {
    fakeAsync((async) {
      // Futures must be created inside the fake zone to complete in it.
      repository.next = Completer();
      container.listen(prayerDataProvider('9541'), (_, _) {});
      async.flushMicrotasks();
      repository.failWith(AppErrorCode.netTimeout);
      async.flushMicrotasks();
      expect(read(), const PrayerDataError(PrayerDataErrorReason.noData));

      repository.next = Completer();
      async.elapse(const Duration(minutes: 4, seconds: 59));
      expect(repository.fetchCount, 1);
      async.elapse(const Duration(seconds: 1));
      expect(repository.fetchCount, 2);
      expect(read(), isA<PrayerDataError>(), reason: 'still fetching');
      repository.succeedWith(_month('2026-12', referenceNow, from: 11));
      async.flushMicrotasks();
      expect(read(), isA<PrayerDataLoaded>());
    });
  });

  test('TX-02: concurrent refreshes share one request', () async {
    repository.cache['2026-12'] = _month('2026-12', referenceNow, from: 11);
    await start();
    final notifier = container.read(prayerDataProvider('9541').notifier);
    final a = notifier.refresh();
    final b = notifier.refresh();
    expect(repository.fetchCount, 1);
    repository.succeedWith(_month('2026-12', referenceNow, from: 11));
    await Future.wait([a, b]);
    expect(repository.fetchCount, 1);
  });

  test('reconnection reloads an Error_NoData state', () async {
    await start();
    repository.failWith(AppErrorCode.netOffline);
    await pumpEventQueue();
    repository.next = Completer();
    connectivity.add(false);
    await pumpEventQueue();
    expect(repository.fetchCount, 1, reason: 'no network yet');
    connectivity.add(true);
    await pumpEventQueue();
    expect(repository.fetchCount, 2);
  });

  test('refreshIfNeeded does nothing while the shown data is fresh', () async {
    repository.cache['2026-12'] = _month('2026-12', referenceNow, from: 11);
    await start();
    await container.read(prayerDataProvider('9541').notifier).refreshIfNeeded();
    expect(repository.fetchCount, 0);
    clock.advance(const Duration(hours: 25));
    unawaited(
      container.read(prayerDataProvider('9541').notifier).refreshIfNeeded(),
    );
    expect(repository.fetchCount, 1);
  });

  test(
    'a month change rebuilds the loader on the new month (M1 rule 7)',
    () async {
      repository.cache['2026-12'] = _month('2026-12', referenceNow, from: 11);
      final january = DateTime(2027, 1, 1, 0, 0, 30);
      repository.cache['2027-01'] = _month('2027-01', january);
      await start();
      clock.instant = january;
      container.read(currentTimeProvider.notifier).refresh();
      await pumpEventQueue();
      final state = read() as PrayerDataLoaded;
      expect(state.schedule.monthKey, '2027-01');
    },
  );

  test('derived providers: next and current prayer', () async {
    repository.cache['2026-12'] = _month('2026-12', referenceNow, from: 11);
    await start();
    // referenceNow 11:58:30, builder times: ogle 13:04.
    expect(container.read(nextPrayerProvider('9541'))!.time, '13:04');
    expect(container.read(currentPrayerProvider('9541'))!.id, 'gunes');
    expect(
      container.read(todayPrayerTimesProvider('9541'))!.date,
      '2026-12-11',
    );
  });

  test(
    'midnight rollover: today and next prayer move to the new day',
    () async {
      repository.cache['2026-12'] = _month('2026-12', referenceNow, from: 11);
      await start();
      clock.instant = DateTime(2026, 12, 11, 23, 59, 30);
      container.read(currentTimeProvider.notifier).refresh();
      expect(container.read(nextPrayerProvider('9541'))!.scheduledAt.day, 12);
      clock.instant = DateTime(2026, 12, 12, 0, 0, 30);
      container.read(currentTimeProvider.notifier).refresh();
      await pumpEventQueue();
      expect(
        container.read(todayPrayerTimesProvider('9541'))!.date,
        '2026-12-12',
      );
      expect(container.read(currentPrayerProvider('9541')), isNull);
      expect(repository.fetchCount, 0);
    },
  );

  test('followingPrayerProvider: the marker after the next, '
      'crossing midnight (ADR 0005 §6)', () async {
    repository.cache['2026-12'] = _month('2026-12', referenceNow, from: 11);
    await start();
    final following = container.read(followingPrayerProvider('9541'))!;
    expect(following.key.id, 'ikindi');
    expect(following.time, '15:23');

    clock.instant = DateTime(2026, 12, 11, 18, 0);
    container.read(currentTimeProvider.notifier).refresh();
    final late = container.read(followingPrayerProvider('9541'))!;
    expect(late.key.id, 'imsak');
    expect(late.scheduledAt.day, 12);
  });
}
