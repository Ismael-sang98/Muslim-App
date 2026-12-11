import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/quran_cache_utils.dart';

void main() {
  group('Quran cache validation', () {
    Map<String, dynamic> verse(int chapterId, int number) => {
      'verse_key': '$chapterId:$number',
      'verse_number': number,
      'text_uthmani': 'نص عربي',
      'translations': [
        {'resource_id': 1, 'text': 'Türkçe'},
        {'resource_id': 2, 'text': 'Français'},
        {'resource_id': 3, 'text': 'English'},
      ],
    };

    test('rejects corrupted JSON without throwing', () {
      expect(decodeQuranMapList('{broken'), isNull);
      expect(decodeQuranMap('[1, 2]'), isNull);
    });

    test('accepts a complete ordered surah and rejects partial data', () {
      final verses = [verse(1, 1), verse(1, 2), verse(1, 3)];
      expect(isValidQuranVerses(verses, 1, expectedCount: 3), isTrue);
      expect(
        isValidQuranVerses(verses.take(2).toList(), 1, expectedCount: 3),
        isFalse,
      );

      final wrongOrder = [verse(1, 2), verse(1, 1), verse(1, 3)];
      expect(isValidQuranVerses(wrongOrder, 1), isFalse);
    });

    test('migrates a legacy verse index to an exact verse number', () {
      expect(
        normalizeLastRead({
          'surahId': 2,
          'surahName': 'Al-Baqarah',
          'verseIndex': 254,
        }),
        {
          'surahId': 2,
          'surahName': 'Al-Baqarah',
          'verseNumber': 255,
          'verseIndex': 254,
        },
      );
      expect(normalizeLastRead({'surahId': 999}), isNull);
    });

    test('keeps valid favorites and removes duplicates or malformed rows', () {
      final normalized = normalizeQuranFavorites([
        {'surahId': 2, 'verseNumber': 255, 'verseKey': '2:255'},
        {'surahId': 2, 'verseNumber': 255, 'verseKey': '2:255'},
        {'surahId': 2, 'verseNumber': 0, 'verseKey': 'bad'},
      ]);

      expect(normalized, hasLength(1));
      expect(normalized.single['verseKey'], '2:255');
    });

    test('bounds the on-disk surah cache using least-recently-used order', () {
      final initial = List<int>.generate(18, (index) => index + 1);
      final updated = boundedSurahCacheOrder(initial, accessedChapterId: 19);
      expect(updated, hasLength(18));
      expect(updated, isNot(contains(1)));
      expect(updated.last, 19);

      final refreshed = boundedSurahCacheOrder(updated, accessedChapterId: 2);
      expect(refreshed.last, 2);
      expect(refreshed.toSet(), hasLength(refreshed.length));
    });
  });
}
