import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/api/prayer_api_service.dart';
import 'package:namaz_vakti/core/hive/models/prayer_cache_model.dart';
import 'package:namaz_vakti/features/prayer_times/data/prayer_times_mapper.dart';
import 'package:namaz_vakti/features/prayer_times/data/prayer_times_repository.dart';

import '../../../helpers/builders.dart';
import '../../../helpers/fake_clock.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/hive_test_env.dart';
import '../../../helpers/mocks.dart';

void main() {
  final hive = HiveTestEnv();
  late Box<PrayerCacheModel> box;
  late MockDio dio;
  late FixedClock clock;
  late PrayerTimesRepository repository;

  setUp(() async {
    await hive.setUp();
    box = await Hive.openBox<PrayerCacheModel>('prayer_cache');
    dio = MockDio();
    clock = FixedClock();
    repository = PrayerTimesRepository(
      PrayerApiService(dio),
      () => box,
      clock.call,
    );
  });
  tearDown(hive.tearDown);

  void answer(Object? data) => when(
    () =>
        dio.get<Object?>(any(), queryParameters: any(named: 'queryParameters')),
  ).thenAnswer((_) async => dioResponse(data));

  Future<void> putMonth(
    String monthKey, {
    int fromDay = 1,
    String districtId = '9541',
    DateTime? cachedAt,
  }) => box.put(
    PrayerCacheModel.keyFor(districtId, monthKey),
    PrayerCacheModel()
      ..moisAnnee = monthKey
      ..villeId = districtId
      ..horairesMensuels = monthSchedule(monthKey, fromDay: fromDay)
      ..cachedAt = cachedAt ?? referenceNow,
  );

  group('fetchAndCache (TX-01)', () {
    test('real 403-row fixture ⇒ the 12 complete months of 2026', () async {
      answer(loadJsonFixture('diyanet_v1_9541_2026-12-11.json'));
      final months = await repository.fetchAndCache('9541');
      expect(months.keys, [
        for (var m = 1; m <= 12; m++) '2026-${m.toString().padLeft(2, '0')}',
      ]);
      expect(months['2026-12']!.days.last.date, '2027-01-01');
      expect(box.containsKey('9541_2027-01'), isFalse, reason: 'partial');
      final stored = box.get('9541_2026-12')!;
      expect(stored.cachedAt, referenceNow);
      final eleventh = stored.horairesMensuels
          .map(dailyTimesFromModel)
          .firstWhere((d) => d.date == '2026-12-11');
      expect(eleventh.imsak, '06:40');
      expect(eleventh.dateHijri, '2 Recep 1448');
    });

    test(
      'INV-03: an invalid response never overwrites a valid cache',
      () async {
        await putMonth('2026-12', fromDay: 11);
        answer({
          'success': true,
          'horaires': [
            {'date': '11 Aralık 2026 Cuma', 'imsak': '06:40'},
          ],
        });
        await expectLater(
          repository.fetchAndCache('9541'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.prayerInvalidPayload,
            ),
          ),
        );
        expect(repository.readCachedMonth('9541', '2026-12'), isNotNull);
      },
    );

    test('a network error is rethrown as AppException', () async {
      when(
        () => dio.get<Object?>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(),
          type: DioExceptionType.connectionError,
        ),
      );
      await expectLater(
        repository.fetchAndCache('9541'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('readCachedMonth', () {
    test('returns a valid month sorted with its cachedAt', () async {
      await putMonth('2026-12', fromDay: 11, cachedAt: DateTime(2026, 12, 10));
      final month = repository.readCachedMonth('9541', '2026-12')!;
      expect(month.days, hasLength(21));
      expect(month.cachedAt, DateTime(2026, 12, 10));
      expect(repository.cachedAt('9541', '2026-12'), DateTime(2026, 12, 10));
    });

    test('incomplete, absent or foreign entries ⇒ null', () async {
      await putMonth('2026-12', fromDay: 12);
      expect(repository.readCachedMonth('9541', '2026-12'), isNull);
      expect(repository.readCachedMonth('9541', '2027-01'), isNull);
      await box.put(
        '9541_2027-02',
        PrayerCacheModel()
          ..moisAnnee = '2027-02'
          ..villeId = '1234'
          ..horairesMensuels = monthSchedule('2027-02')
          ..cachedAt = referenceNow,
      );
      expect(repository.readCachedMonth('9541', '2027-02'), isNull);
    });

    test('readCachedMonthsFrom keeps valid months ≥ the given month', () async {
      await putMonth('2026-11');
      await putMonth('2026-12', fromDay: 11);
      await putMonth('2027-01');
      await putMonth('2027-02', fromDay: 3);
      await putMonth('2027-01', districtId: '1111');
      final months = repository.readCachedMonthsFrom('9541', '2026-12');
      expect(months.map((m) => m.monthKey), ['2026-12', '2027-01']);
    });
  });
}
