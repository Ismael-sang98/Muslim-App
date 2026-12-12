import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/domain/surah.dart';

void main() {
  const fatiha = Surah(
    id: 1,
    nameSimple: 'Al-Fatihah',
    nameArabic: 'الفاتحة',
    versesCount: 7,
    translatedName: 'Açılış',
  );
  const baqarah = Surah(
    id: 2,
    nameSimple: 'Al-Baqarah',
    nameArabic: 'البقرة',
    versesCount: 286,
    translatedName: 'İnek',
  );
  const imran = Surah(
    id: 3,
    nameSimple: "Ali 'Imran",
    nameArabic: 'آل عمران',
    versesCount: 200,
  );
  const surahs = [fatiha, baqarah, imran];

  test('30 juz, each starting on a surah of the Quran', () {
    expect(juzStartSurah, hasLength(juzCount));
    expect(juzStartSurah.first, 1);
    expect(juzStartSurah.last, 78);
    expect(juzStartSurah.every((id) => id >= 1 && id <= 114), isTrue);
  });

  test('Bismillah header except Al-Fatihah and At-Tawbah', () {
    Surah of(int id) =>
        Surah(id: id, nameSimple: '', nameArabic: '', versesCount: 3);
    expect(of(1).hasBismillahHeader, isFalse);
    expect(of(9).hasBismillahHeader, isFalse);
    expect(of(2).hasBismillahHeader, isTrue);
    expect(of(114).hasBismillahHeader, isTrue);
  });

  test('meaning shown only in its own language', () {
    expect(baqarah.meaningIn('en'), 'İnek');
    expect(baqarah.meaningIn('tr'), isEmpty);
    const turkish = Surah(
      id: 2,
      nameSimple: 'Al-Baqarah',
      nameArabic: 'البقرة',
      versesCount: 286,
      translatedName: 'İnek',
      meaningLanguage: 'tr',
    );
    expect(turkish.meaningIn('tr'), 'İnek');
    expect(turkish.meaningIn('fr'), isEmpty);
  });

  group('filterSurahs', () {
    test('ignores case and Turkish diacritics', () {
      expect(filterSurahs(surahs, 'baqa'), [baqarah]);
      expect(filterSurahs(surahs, 'inek'), [baqarah]);
      expect(filterSurahs(surahs, 'ACILIS'), [fatiha]);
    });

    test('matches the Arabic name and the number', () {
      expect(filterSurahs(surahs, 'البقرة'), [baqarah]);
      expect(filterSurahs(surahs, '3'), [imran]);
    });
  });

  test('adjacentSurahs has no neighbour past either end', () {
    expect(adjacentSurahs(surahs, 1), (previous: null, next: baqarah));
    expect(adjacentSurahs(surahs, 2), (previous: fatiha, next: imran));
    expect(adjacentSurahs(surahs, 3), (previous: baqarah, next: null));
  });

  test('clampVerse keeps a verse inside the surah', () {
    expect(fatiha.clampVerse(9), 7);
    expect(fatiha.clampVerse(0), 1);
  });

  test('revelation place from the API', () {
    expect(RevelationPlace.fromApi('makkah'), RevelationPlace.makkah);
    expect(RevelationPlace.fromApi('madinah'), RevelationPlace.madinah);
    expect(RevelationPlace.fromApi(null), RevelationPlace.unknown);
  });
}
