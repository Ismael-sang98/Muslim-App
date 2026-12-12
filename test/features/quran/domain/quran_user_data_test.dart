import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/domain/quran_user_data.dart';

void main() {
  group('LastRead', () {
    test('migrates a legacy verse index to the verse number', () {
      final lastRead = LastRead.fromJson({
        'surahId': 2,
        'surahName': 'Al-Baqarah',
        'verseIndex': 254,
      });
      expect(lastRead?.verseNumber, 255);
      expect(lastRead?.toJson()['verseIndex'], 254);
    });

    test('rejects unusable entries', () {
      expect(LastRead.fromJson({'surahId': 999}), isNull);
      expect(LastRead.fromJson('broken'), isNull);
      expect(
        LastRead.fromJson({'surahId': 1, 'surahName': ' ', 'verseNumber': 1}),
        isNull,
      );
    });
  });

  group('QuranFavorite', () {
    test('an entry without lang was Turkish (TX-07 compatibility)', () {
      final favorite = QuranFavorite.fromJson({
        'surahId': 2,
        'surahName': 'Al-Baqarah',
        'verseNumber': 255,
        'verseKey': '2:255',
        'arabic': 'ٱللَّهُ',
        'trText': 'Allah',
      });
      expect(favorite?.lang, 'tr');
      expect(favorite?.translation, 'Allah');
    });

    test('round-trips through its stored form', () {
      const favorite = QuranFavorite(
        surahId: 1,
        surahName: 'Al-Fatihah',
        verseNumber: 2,
        verseKey: '1:2',
        arabic: 'ٱلْحَمْدُ',
        translation: 'Louange',
        lang: 'fr',
      );
      expect(QuranFavorite.fromJson(favorite.toJson()), favorite);
      expect(favorite.toJson()['trText'], 'Louange');
    });
  });

  QuranFavorite favorite(String key) => QuranFavorite(
    surahId: int.parse(key.split(':').first),
    surahName: 'S',
    verseNumber: int.parse(key.split(':').last),
    verseKey: key,
    arabic: 'ا',
    translation: 't',
    lang: 'tr',
  );

  test('normalizeFavorites drops duplicates and malformed rows', () {
    final normalized = normalizeFavorites([
      favorite('2:255').toJson(),
      favorite('2:255').toJson(),
      {'surahId': 200, 'verseNumber': 1, 'verseKey': '200:1'},
      'garbage',
    ]);
    expect(normalized.map((f) => f.verseKey), ['2:255']);
    expect(normalizeFavorites('not a list'), isEmpty);
  });

  test('toggleFavorite adds then removes by key (TX-07)', () {
    final added = toggleFavorite([favorite('1:1')], favorite('2:255'));
    expect(added.map((f) => f.verseKey), ['1:1', '2:255']);
    final removed = toggleFavorite(added, favorite('1:1'));
    expect(removed.map((f) => f.verseKey), ['2:255']);
    expect(removeFavorite(removed, '2:255'), isEmpty);
  });
}
