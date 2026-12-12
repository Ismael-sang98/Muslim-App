import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/features/quran/data/quran_repository.dart';

import '../../../helpers/fake_quran.dart';

void main() {
  late InMemoryQuranCacheStore store;
  late FakeQuranApi api;
  var now = DateTime(2026, 12, 12, 10);

  QuranRepository repository() => QuranRepository(api, store, now: () => now);

  setUp(() {
    store = InMemoryQuranCacheStore();
    api = FakeQuranApi();
    now = DateTime(2026, 12, 12, 10);
  });

  group('chapters (PRD M9.1)', () {
    test('fetches, stores and dates them when nothing is cached', () async {
      final surahs = await repository().chapters();
      expect(surahs, hasLength(114));
      expect(store.values['chapters'], isNotNull);
      expect(store.values['chapters_cached_at'], now.toIso8601String());
    });

    test('a fresh cache is used without calling the API', () async {
      store.values['chapters'] = encode(chaptersJson());
      store.values['chapters_cached_at'] = now
          .subtract(const Duration(days: 29))
          .toIso8601String();
      await repository().chapters();
      expect(api.chapterCalls, 0);
    });

    test('a cache aged 30 days is served, then refreshed silently', () async {
      store.values['chapters'] = encode(chaptersJson());
      store.values['chapters_cached_at'] = now
          .subtract(const Duration(days: 30))
          .toIso8601String();
      api.failure = Exception('offline');
      final surahs = await repository().chapters();
      await Future<void>.delayed(Duration.zero);
      expect(surahs, hasLength(114));
      expect(api.chapterCalls, 1);
      expect(store.values['chapters'], isNotNull);
    });

    test('an invalid cache is deleted and replaced', () async {
      store.values['chapters'] = encode(chaptersJson()..removeLast());
      final surahs = await repository().chapters();
      expect(surahs, hasLength(114));
      expect(api.chapterCalls, 1);
    });

    test('an invalid payload is QURAN_PAYLOAD_INVALID', () async {
      api.chapters = chaptersJson()..removeLast();
      await expectLater(
        repository().chapters(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.quranPayloadInvalid,
          ),
        ),
      );
    });
  });

  group('surah verses', () {
    test('validated network verses are cached', () async {
      api.verses[1] = surahJson(1, 7);
      final verses = await repository().surahVerses(1, expectedCount: 7);
      expect(verses, hasLength(7));
      expect(store.surahs[1], isNotNull);
    });

    test('a partial cache is dropped and fetched again', () async {
      store.surahs[1] = encode(surahJson(1, 6));
      api.verses[1] = surahJson(1, 7);
      final verses = await repository().surahVerses(1, expectedCount: 7);
      expect(verses, hasLength(7));
    });

    test('never caches a partial response', () async {
      api.verses[1] = surahJson(1, 6);
      await expectLater(
        repository().surahVerses(1, expectedCount: 7),
        throwsA(isA<ApiException>()),
      );
      expect(store.surahs[1], isNull);
    });
  });

  group('daily verse (PRD §5.11)', () {
    test('one draw per local day', () async {
      api.randomVerse = verseJson(2, 255);
      final first = await repository().dailyVerse();
      final second = await repository().dailyVerse();
      expect(first?.verseKey, '2:255');
      expect(second?.verseKey, '2:255');
      expect(api.randomCalls, 1);
    });

    test('a new day draws again; a failure keeps the last verse', () async {
      api.randomVerse = verseJson(2, 255);
      await repository().dailyVerse();
      now = now.add(const Duration(days: 1));
      api.failure = Exception('offline');
      final verse = await repository().dailyVerse();
      expect(verse?.verseKey, '2:255');
      expect(api.randomCalls, 2);
    });
  });

  group('search (PRD M9.3)', () {
    test('uses the API online', () async {
      api.searchResults = [verseJson(2, 255, word: 'throne')];
      final results = await repository().search('throne', 'en');
      expect(results.single.verseKey, '2:255');
    });

    test('falls back to the cached surahs offline', () async {
      store.surahs[2] = encode([
        verseJson(2, 1),
        verseJson(2, 2, word: 'Kürsî'),
      ]);
      api.failure = Exception('offline');
      final results = await repository().search('kursi', 'tr');
      expect(results.map((v) => v.verseKey), ['2:2']);
    });

    test('offline results stop at 20', () async {
      store.surahs[3] = encode([
        for (var n = 1; n <= 30; n++) verseJson(3, n, word: 'light'),
      ]);
      final results = await repository().searchOffline('light', 'en');
      expect(results, hasLength(QuranRepository.searchLimit));
    });
  });
}
