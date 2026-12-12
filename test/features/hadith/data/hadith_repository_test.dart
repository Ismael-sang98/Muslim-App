import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_codec.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_repository.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';

import '../../../helpers/fake_hadith.dart';

Matcher _code(AppErrorCode code) =>
    isA<AppException>().having((e) => e.code, 'code', code);

void main() {
  late InMemoryHadithCacheStore store;
  late FakeHadithApi api;
  late HadithRepository repository;

  setUp(() {
    store = InMemoryHadithCacheStore();
    api = FakeHadithApi({
      'tur-bukhari': hadithPayload('Sahih-i Buhari', ['Bir', 'İki']),
      'eng-qudsi': hadithPayload('Forty Hadith Qudsi', ['One']),
    });
    repository = HadithRepository(api, store);
  });

  test('a miss downloads the edition and caches it', () async {
    final result = await repository.edition('tr', 'bukhari');

    expect(result.usedFallback, isFalse);
    expect(result.edition.id, 'tur-bukhari');
    expect(result.edition.hadiths.map((h) => h.text), ['Bir', 'İki']);
    expect(api.fetched, ['tur-bukhari']);
    expect(store.values.keys, ['tur-bukhari']);
  });

  test('a hit is served from the cache without network', () async {
    store.values['tur-bukhari'] = jsonEncode(
      HadithCodec.encode(
        const HadithEdition(
          id: 'tur-bukhari',
          collectionName: 'Önbellek',
          hadiths: [Hadith(number: 9, text: 'Cached')],
        ),
      ),
    );

    final result = await repository.edition('tr', 'bukhari');

    expect(result.edition.collectionName, 'Önbellek');
    expect(api.fetched, isEmpty);
  });

  test('a download relays its progress; a cache hit reports none', () async {
    final seen = <(int, int)>[];
    api.progress = [(10, 40), (40, 40)];

    await repository.edition(
      'tr',
      'bukhari',
      onProgress: (received, total) => seen.add((received, total)),
    );
    expect(seen, [(10, 40), (40, 40)]);

    seen.clear();
    await repository.edition(
      'tr',
      'bukhari',
      onProgress: (received, total) => seen.add((received, total)),
    );
    expect(seen, isEmpty);
    expect(api.fetched, ['tur-bukhari']);
  });

  test('English fallback: tr/qudsi is the English edition, flagged', () async {
    final result = await repository.edition('tr', 'qudsi');

    expect(result.usedFallback, isTrue);
    expect(result.edition.id, 'eng-qudsi');
    expect(api.fetched, ['eng-qudsi']);
  });

  test('a corrupted cache entry is deleted and refetched', () async {
    store.values['tur-bukhari'] = '{not json';

    final result = await repository.edition('tr', 'bukhari');

    expect(result.edition.hadiths, hasLength(2));
    expect(api.fetched, ['tur-bukhari']);
    expect(store.values['tur-bukhari'], contains('Sahih-i Buhari'));
  });

  test('a malformed download is HADITH_PARSE_ERROR and not cached', () async {
    api.payloads['tur-bukhari'] = {'metadata': <String, Object?>{}};

    await expectLater(
      repository.edition('tr', 'bukhari'),
      throwsA(_code(AppErrorCode.hadithParseError)),
    );
    expect(store.values, isEmpty);
  });

  test('an unknown collection is HADITH_PARSE_ERROR', () async {
    await expectLater(
      repository.edition('tr', 'unknown'),
      throwsA(_code(AppErrorCode.hadithParseError)),
    );
  });

  test('refresh replaces the cache once the download succeeds', () async {
    await repository.edition('tr', 'bukhari');
    api.payloads['tur-bukhari'] = hadithPayload('Yeni', ['Üç']);

    final result = await repository.refresh('tr', 'bukhari');

    expect(result.edition.collectionName, 'Yeni');
    expect(store.values['tur-bukhari'], contains('Yeni'));
  });

  test('a failed refresh keeps the cached edition', () async {
    await repository.edition('tr', 'bukhari');
    api.failure = const ApiException(AppErrorCode.netOffline);

    await expectLater(
      repository.refresh('tr', 'bukhari'),
      throwsA(_code(AppErrorCode.netOffline)),
    );
    expect(store.values['tur-bukhari'], contains('Sahih-i Buhari'));
  });
}
