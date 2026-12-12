import '../../../core/utils/turkish_text.dart';

/// Where a surah was revealed (quran.com `revelation_place`).
enum RevelationPlace {
  makkah,
  madinah,
  unknown;

  static RevelationPlace fromApi(Object? raw) => switch (raw) {
    'makkah' => makkah,
    'madinah' => madinah,
    _ => unknown,
  };
}

/// A chapter of the Quran (GLOSSARY `Surah`), id ∈ [1, 114].
class Surah {
  const Surah({
    required this.id,
    required this.nameSimple,
    required this.nameArabic,
    required this.versesCount,
    this.translatedName = '',
    this.meaningLanguage = 'en',
    this.revelationPlace = RevelationPlace.unknown,
  });

  final int id;

  /// Latin transliteration, e.g. `Al-Baqarah`.
  final String nameSimple;
  final String nameArabic;

  /// Meaning of the name in the API's language (may be empty).
  final String translatedName;

  /// Language code of [translatedName] (`en`, `tr`, `fr`…).
  final String meaningLanguage;
  final int versesCount;
  final RevelationPlace revelationPlace;

  /// The meaning when it is written in [lang], otherwise empty: a Turkish
  /// screen never shows an English meaning.
  String meaningIn(String lang) =>
      meaningLanguage == lang ? translatedName : '';

  /// Whether the reader shows a Bismillah above verse 1: never for
  /// At-Tawbah (9, PRD M9.4), nor for Al-Fatihah (1) whose verse 1 *is*
  /// the Bismillah.
  bool get hasBismillahHeader => id != 1 && id != 9;

  /// `verseNumber` clamped to this surah's range.
  int clampVerse(int verseNumber) => verseNumber.clamp(1, versesCount);

  @override
  bool operator ==(Object other) =>
      other is Surah &&
      other.id == id &&
      other.nameSimple == nameSimple &&
      other.nameArabic == nameArabic &&
      other.translatedName == translatedName &&
      other.meaningLanguage == meaningLanguage &&
      other.versesCount == versesCount &&
      other.revelationPlace == revelationPlace;

  @override
  int get hashCode => Object.hash(
    id,
    nameSimple,
    nameArabic,
    translatedName,
    meaningLanguage,
    versesCount,
    revelationPlace,
  );
}

/// First surah of each juz (index 0 = juz 1), PRD M9.2.
const List<int> juzStartSurah = [
  1, 2, 2, 3, 4, 4, 5, 6, 7, 8, //
  9, 11, 12, 15, 17, 18, 21, 23, 25, 27, //
  29, 33, 36, 39, 41, 46, 51, 58, 67, 78, //
];

/// Number of juz in the Quran.
const int juzCount = 30;

/// Surahs whose Latin name, meaning or Arabic name contains [query]
/// (Turkish diacritics and case ignored), in their original order.
List<Surah> filterSurahs(List<Surah> surahs, String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return surahs;
  final key = searchKey(trimmed);
  return surahs
      .where(
        (surah) =>
            searchKey(surah.nameSimple).contains(key) ||
            searchKey(surah.translatedName).contains(key) ||
            surah.nameArabic.contains(trimmed) ||
            '${surah.id}' == trimmed,
      )
      .toList(growable: false);
}

/// Neighbours of [surahId] in reading order (`null` at both ends).
({Surah? previous, Surah? next}) adjacentSurahs(
  List<Surah> surahs,
  int surahId,
) {
  final index = surahs.indexWhere((surah) => surah.id == surahId);
  if (index < 0) return (previous: null, next: null);
  return (
    previous: index > 0 ? surahs[index - 1] : null,
    next: index < surahs.length - 1 ? surahs[index + 1] : null,
  );
}
