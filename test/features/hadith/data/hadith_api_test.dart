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
        () => mockDio.get<Object?>('$_base/eng-bukhari.min.json'),
      ).thenAnswer((_) async => _response(_fakePayload('Sahih al-Bukhari')));

      final result = await service.fetchEdition('eng-bukhari');

      expect(result, _fakePayload('Sahih al-Bukhari'));
    });

    test('1b — un corps texte est décodé', () async {
      when(
        () => mockDio.get<Object?>('$_base/eng-bukhari.min.json'),
      ).thenAnswer(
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
        () => mockDio.get<Object?>('$_base/eng-bukhari.min.json'),
      ).thenThrow(_dioError(DioExceptionType.badResponse, statusCode: 404));

      when(
        () => mockDio.get<Object?>('$_base/eng-bukhari.json'),
      ).thenAnswer((_) async => _response(_fakePayload('Sahih al-Bukhari')));

      final result = await service.fetchEdition('eng-bukhari');

      expect(result, _fakePayload('Sahih al-Bukhari'));
    });

    test('3 — timeout réseau → NET_TIMEOUT', () async {
      when(
        () => mockDio.get<Object?>('$_base/eng-bukhari.min.json'),
      ).thenThrow(_dioError(DioExceptionType.connectionTimeout));

      expect(
        () => service.fetchEdition('eng-bukhari'),
        throwsA(_code(AppErrorCode.netTimeout)),
      );
    });

    test('4 — pas de réseau → NET_OFFLINE', () async {
      when(
        () => mockDio.get<Object?>('$_base/eng-bukhari.min.json'),
      ).thenThrow(_dioError(DioExceptionType.connectionError));

      expect(
        () => service.fetchEdition('eng-bukhari'),
        throwsA(_code(AppErrorCode.netOffline)),
      );
    });

    test('5 — JSON malformé (String invalide) → HADITH_PARSE_ERROR', () async {
      when(
        () => mockDio.get<Object?>('$_base/eng-bukhari.min.json'),
      ).thenAnswer(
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
