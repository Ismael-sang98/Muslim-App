import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/api/dio_factory.dart';
import 'package:namaz_vakti/core/api/prayer_api_service.dart';
import 'package:namaz_vakti/core/api/quran_api_service.dart';

import '../../helpers/mocks.dart';

DioException _dio(DioExceptionType type, {int? status, Object? error}) {
  final options = RequestOptions();
  return DioException(
    requestOptions: options,
    type: type,
    error: error,
    response: status == null
        ? null
        : Response<Object?>(requestOptions: options, statusCode: status),
  );
}

DioException _status(int status) =>
    _dio(DioExceptionType.badResponse, status: status);

Matcher _api(AppErrorCode code) =>
    isA<ApiException>().having((e) => e.code, 'code', code);

void main() {
  group('mapDioError — transport', () {
    for (final source in ApiSource.values) {
      test('${source.name}: every timeout ⇒ NET_TIMEOUT', () {
        for (final type in [
          DioExceptionType.connectionTimeout,
          DioExceptionType.sendTimeout,
          DioExceptionType.receiveTimeout,
          DioExceptionType.transformTimeout,
        ]) {
          expect(
            mapDioError(_dio(type), source: source),
            _api(AppErrorCode.netTimeout),
          );
        }
      });

      test('${source.name}: no connection ⇒ NET_OFFLINE', () {
        for (final type in [
          DioExceptionType.connectionError,
          DioExceptionType.badCertificate,
          DioExceptionType.cancel,
          DioExceptionType.unknown,
        ]) {
          expect(
            mapDioError(_dio(type), source: source),
            _api(AppErrorCode.netOffline),
          );
        }
      });
    }

    test('an AppException carried by the DioException is returned as is', () {
      const carried = ApiException(AppErrorCode.quranKeyMissing);
      final e = _dio(DioExceptionType.unknown, error: carried);
      expect(mapDioError(e, source: ApiSource.quran), same(carried));
    });

    test('the original DioException is kept as cause, never in toString', () {
      final e = _status(500);
      final mapped = mapDioError(e, source: ApiSource.prayer);
      expect(mapped.cause, same(e));
      expect(mapped.toString(), 'ApiException(NET_SERVER)');
    });
  });

  group('mapDioError — Diyanet proxy statuses (TRD §3.1)', () {
    AppException map(int status) =>
        mapDioError(_status(status), source: ApiSource.prayer);

    test('400 ⇒ NET_BAD_REQUEST', () {
      expect(map(400), _api(AppErrorCode.netBadRequest));
    });
    test('429 ⇒ NET_RATE_LIMITED', () {
      expect(map(429), _api(AppErrorCode.netRateLimited));
    });
    test('503 ⇒ DIYANET_STRUCTURE_CHANGED', () {
      expect(map(503), _api(AppErrorCode.diyanetStructureChanged));
    });
    test('DEF-09: a proxy 504 is a timeout, not a server error', () {
      expect(map(504), _api(AppErrorCode.netTimeout));
    });
    test('other ≥ 400 ⇒ NET_SERVER carrying the status', () {
      for (final status in [401, 404, 500, 502]) {
        final mapped = map(status);
        expect(mapped, _api(AppErrorCode.netServer));
        expect(mapped.params, {'status': status});
      }
    });
    test('missing response ⇒ NET_SERVER 500', () {
      final mapped = mapDioError(
        _dio(DioExceptionType.badResponse),
        source: ApiSource.prayer,
      );
      expect(mapped.params, {'status': 500});
    });
  });

  group('mapDioError — quran.com and hadith statuses', () {
    test('quran 401/403 ⇒ QURAN_KEY_REJECTED', () {
      for (final status in [401, 403]) {
        expect(
          mapDioError(_status(status), source: ApiSource.quran),
          _api(AppErrorCode.quranKeyRejected),
        );
      }
    });
    test('quran and hadith keep any other status as NET_SERVER', () {
      for (final source in [ApiSource.quran, ApiSource.hadith]) {
        for (final status in [400, 429, 503, 504]) {
          final mapped = mapDioError(_status(status), source: source);
          expect(mapped, _api(AppErrorCode.netServer));
          expect(mapped.params, {'status': status});
        }
      }
    });
  });

  group('PrayerApiService', () {
    late MockDio dio;
    late PrayerApiService service;

    setUp(() {
      dio = MockDio();
      service = PrayerApiService(dio);
    });

    void answer(Object? data, {int status = 200}) => when(
      () => dio.get<Object?>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer((_) async => dioResponse(data, statusCode: status));

    test('returns the horaires rows of a successful payload', () async {
      answer({
        'success': true,
        'horaires': [
          {'date': '11 Aralık 2026 Cuma', 'imsak': '06:41'},
        ],
      });
      final rows = await service.fetchMonthlyPrayers('9541');
      expect(rows.single['imsak'], '06:41');
    });

    test('invalid envelopes ⇒ PRAYER_INVALID_PAYLOAD', () async {
      for (final payload in <Object?>[
        {'success': false, 'horaires': <Object?>[]},
        {'success': true},
        {
          'success': true,
          'horaires': ['not a row'],
        },
        'not json',
      ]) {
        answer(payload);
        await expectLater(
          service.fetchMonthlyPrayers('9541'),
          throwsA(_api(AppErrorCode.prayerInvalidPayload)),
        );
      }
    });

    test('a non-200 success status ⇒ NET_SERVER', () async {
      answer(const <String, Object?>{}, status: 204);
      await expectLater(
        service.fetchMonthlyPrayers('9541'),
        throwsA(_api(AppErrorCode.netServer)),
      );
    });

    test('DEF-09: a 504 from the proxy surfaces as NET_TIMEOUT', () async {
      when(
        () => dio.get<Object?>(
          any(),
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenThrow(_status(504));
      await expectLater(
        service.fetchMonthlyPrayers('9541'),
        throwsA(_api(AppErrorCode.netTimeout)),
      );
    });
  });

  group('QuranApiService payloads', () {
    test('a malformed payload ⇒ QURAN_PAYLOAD_INVALID', () async {
      final dio = MockDio();
      when(
        () => dio.get<Object?>(any()),
      ).thenAnswer((_) async => dioResponse('<html>503</html>'));
      await expectLater(
        QuranApiService(dio).fetchChapters(),
        throwsA(_api(AppErrorCode.quranPayloadInvalid)),
      );
    });

    test('a 403 from quran.com ⇒ QURAN_KEY_REJECTED', () async {
      final dio = MockDio();
      when(() => dio.get<Object?>(any())).thenThrow(_status(403));
      await expectLater(
        QuranApiService(dio).fetchChapters(),
        throwsA(_api(AppErrorCode.quranKeyRejected)),
      );
    });
  });
}
