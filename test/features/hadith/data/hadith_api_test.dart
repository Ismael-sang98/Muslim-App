import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/config/hadith_editions.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_api.dart';

import '../../../helpers/mocks.dart';

// ── Helpers ────────────────────────────────────────────────────────────────────

Matcher _code(AppErrorCode code) =>
    isA<ApiException>().having((e) => e.code, 'code', code);

const _base = 'https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1/editions';

Map<String, dynamic> _fakePayload(String name) => {
  'metadata': {'name': name},
  'hadiths': [
    {'hadithnumber': 1, 'text': 'Hadith one'},
    {'hadithnumber': 2, 'text': 'Hadith two'},
  ],
};

Response<Object?> _response(Map<String, dynamic> body) => Response(
  requestOptions: RequestOptions(path: ''),
  statusCode: 200,
  data: body,
);

DioException _dioError(
  DioExceptionType type, {
  int? statusCode,
  RequestOptions? opts,
}) => DioException(
  requestOptions: opts ?? RequestOptions(path: ''),
  type: type,
  response: statusCode != null
      ? Response(
          requestOptions: opts ?? RequestOptions(path: ''),
          statusCode: statusCode,
        )
      : null,
);

Future<Response<Object?>> _get(MockDio dio, String url) => dio.get<Object?>(
  url,
  options: any(named: 'options'),
  onReceiveProgress: any(named: 'onReceiveProgress'),
);

Response<Object?> _bytes(List<int> body, {String? encoding}) => Response(
  requestOptions: RequestOptions(path: ''),
  statusCode: 200,
  data: body,
  headers: Headers.fromMap({
    if (encoding != null) HttpHeaders.contentEncodingHeader: [encoding],
  }),
);

// ── Tests ──────────────────────────────────────────────────────────────────────

void main() {
  late MockDio mockDio;
  late HadithApi service;

  setUp(() {
    mockDio = MockDio();
    service = HadithApi(mockDio);
    registerFallbackValue(Options());
  });

  group('HadithApi.fetchEdition', () {
    test('1 — .min.json disponible → JSON brut de l\'édition', () async {
      when(
        () => _get(mockDio, '$_base/eng-bukhari.min.json'),
      ).thenAnswer((_) async => _response(_fakePayload('Sahih al-Bukhari')));

      final result = await service.fetchEdition('eng-bukhari');

      expect(result, _fakePayload('Sahih al-Bukhari'));
    });

    test('1b — un corps texte est décodé', () async {
      when(() => _get(mockDio, '$_base/eng-bukhari.min.json')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: '{"hadiths":[]}',
        ),
      );

      expect(await service.fetchEdition('eng-bukhari'), {
        'hadiths': <Object?>[],
      });
    });

    test('2 — .min.json → 404, .json disponible → fallback réussi', () async {
      when(
        () => _get(mockDio, '$_base/eng-bukhari.min.json'),
      ).thenThrow(_dioError(DioExceptionType.badResponse, statusCode: 404));

      when(
        () => _get(mockDio, '$_base/eng-bukhari.json'),
      ).thenAnswer((_) async => _response(_fakePayload('Sahih al-Bukhari')));

      final result = await service.fetchEdition('eng-bukhari');

      expect(result, _fakePayload('Sahih al-Bukhari'));
    });

    test('3 — timeout réseau → NET_TIMEOUT', () async {
      when(
        () => _get(mockDio, '$_base/eng-bukhari.min.json'),
      ).thenThrow(_dioError(DioExceptionType.connectionTimeout));

      expect(
        () => service.fetchEdition('eng-bukhari'),
        throwsA(_code(AppErrorCode.netTimeout)),
      );
    });

    test('4 — pas de réseau → NET_OFFLINE', () async {
      when(
        () => _get(mockDio, '$_base/eng-bukhari.min.json'),
      ).thenThrow(_dioError(DioExceptionType.connectionError));

      expect(
        () => service.fetchEdition('eng-bukhari'),
        throwsA(_code(AppErrorCode.netOffline)),
      );
    });

    test('5 — JSON malformé (String invalide) → HADITH_PARSE_ERROR', () async {
      when(() => _get(mockDio, '$_base/eng-bukhari.min.json')).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: 200,
          data: 'not-json-at-all',
        ),
      );

      expect(
        () => service.fetchEdition('eng-bukhari'),
        throwsA(_code(AppErrorCode.hadithParseError)),
      );
    });

    test(
      '6 — corps gzip en octets → décompressé puis décodé (ADR 0008)',
      () async {
        final body = gzip.encode(utf8.encode(jsonEncode(_fakePayload('Ş'))));
        when(
          () => _get(mockDio, '$_base/eng-bukhari.min.json'),
        ).thenAnswer((_) async => _bytes(body, encoding: 'gzip'));

        expect(await service.fetchEdition('eng-bukhari'), _fakePayload('Ş'));
      },
    );

    test('7 — corps non compressé en octets → décodé', () async {
      final body = utf8.encode(jsonEncode(_fakePayload('Muslim')));
      when(
        () => _get(mockDio, '$_base/eng-bukhari.min.json'),
      ).thenAnswer((_) async => _bytes(body));

      expect(await service.fetchEdition('eng-bukhari'), _fakePayload('Muslim'));
    });

    test('8 — gzip invalide → HADITH_PARSE_ERROR', () async {
      when(
        () => _get(mockDio, '$_base/eng-bukhari.min.json'),
      ).thenAnswer((_) async => _bytes([1, 2, 3], encoding: 'gzip'));

      expect(
        () => service.fetchEdition('eng-bukhari'),
        throwsA(_code(AppErrorCode.hadithParseError)),
      );
    });

    test('9 — demande gzip en octets et relaie la progression', () async {
      final seen = <(int, int)>[];
      when(() => _get(mockDio, '$_base/eng-bukhari.min.json')).thenAnswer((
        invocation,
      ) async {
        final options = invocation.namedArguments[#options] as Options;
        expect(options.responseType, ResponseType.bytes);
        expect(options.headers?[HttpHeaders.acceptEncodingHeader], 'gzip');
        final progress =
            invocation.namedArguments[#onReceiveProgress] as ProgressCallback;
        progress(50, 200);
        return _response(_fakePayload('Sahih al-Bukhari'));
      });

      await service.fetchEdition(
        'eng-bukhari',
        onProgress: (received, total) => seen.add((received, total)),
      );

      expect(seen, [(50, 200)]);
    });
  });

  group('editionFor — collections indisponibles', () {
    test('6 — editionFor("tr","qudsi") == null (indisponible en turc)', () {
      expect(editionFor('tr', 'qudsi'), isNull);
    });

    test('6b — editionFor("en","qudsi") != null (disponible en anglais)', () {
      expect(editionFor('en', 'qudsi'), isNotNull);
      expect(editionFor('en', 'qudsi'), 'eng-qudsi');
    });
  });
}
