/// Last verse read in text mode (GLOSSARY `lastRead`, key `last_read`).
class LastRead {
  const LastRead({
    required this.surahId,
    required this.surahName,
    required this.verseNumber,
  });

  final int surahId;
  final String surahName;
  final int verseNumber;

  /// Reads the stored map; legacy entries only carry `verseIndex`
  /// (`verseNumber − 1`). `null` when unusable.
  static LastRead? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final surahId = raw['surahId'];
    final surahName = raw['surahName'];
    final saved = raw['verseNumber'];
    final legacyIndex = raw['verseIndex'];
    final verseNumber = saved is int
        ? saved
        : legacyIndex is int
        ? legacyIndex + 1
        : null;
    if (surahId is! int ||
        surahId < 1 ||
        surahId > 114 ||
        surahName is! String ||
        surahName.trim().isEmpty ||
        verseNumber == null ||
        verseNumber < 1) {
      return null;
    }
    return LastRead(
      surahId: surahId,
      surahName: surahName,
      verseNumber: verseNumber,
    );
  }

  /// Stored form; `verseIndex` is kept for older readers (docs/04 §3.3).
  Map<String, Object> toJson() => {
    'surahId': surahId,
    'surahName': surahName,
    'verseNumber': verseNumber,
    'verseIndex': verseNumber - 1,
  };

  LastRead withVerse(int number) =>
      LastRead(surahId: surahId, surahName: surahName, verseNumber: number);

  @override
  bool operator ==(Object other) =>
      other is LastRead &&
      other.surahId == surahId &&
      other.surahName == surahName &&
      other.verseNumber == verseNumber;

  @override
  int get hashCode => Object.hash(surahId, surahName, verseNumber);
}

final RegExp _verseKey = RegExp(r'^\d{1,3}:\d{1,3}$');

/// Favourite verse (GLOSSARY `QuranFavorite`), unique by [verseKey].
///
/// Stores the translation of the language active when it was added, with
/// that [lang] (TX-07, fixes DEF-06). The stored field keeps its legacy
/// name `trText`; entries without `lang` were Turkish.
class QuranFavorite {
  const QuranFavorite({
    required this.surahId,
    required this.surahName,
    required this.verseNumber,
    required this.verseKey,
    required this.arabic,
    required this.translation,
    required this.lang,
  });

  final int surahId;
  final String surahName;
  final int verseNumber;
  final String verseKey;
  final String arabic;
  final String translation;
  final String lang;

  static QuranFavorite? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final surahId = raw['surahId'];
    final verseNumber = raw['verseNumber'];
    final verseKey = raw['verseKey'];
    if (surahId is! int ||
        surahId < 1 ||
        surahId > 114 ||
        verseNumber is! int ||
        verseNumber < 1 ||
        verseKey is! String ||
        !_verseKey.hasMatch(verseKey)) {
      return null;
    }
    final lang = raw['lang'];
    return QuranFavorite(
      surahId: surahId,
      surahName: _string(raw['surahName']),
      verseNumber: verseNumber,
      verseKey: verseKey,
      arabic: _string(raw['arabic']),
      translation: _string(raw['trText']),
      lang: lang is String && lang.isNotEmpty ? lang : 'tr',
    );
  }

  Map<String, Object> toJson() => {
    'surahId': surahId,
    'surahName': surahName,
    'verseNumber': verseNumber,
    'verseKey': verseKey,
    'arabic': arabic,
    'trText': translation,
    'lang': lang,
  };

  static String _string(Object? value) => value is String ? value : '';

  @override
  bool operator ==(Object other) =>
      other is QuranFavorite &&
      other.verseKey == verseKey &&
      other.surahId == surahId &&
      other.surahName == surahName &&
      other.verseNumber == verseNumber &&
      other.arabic == arabic &&
      other.translation == translation &&
      other.lang == lang;

  @override
  int get hashCode => Object.hash(
    verseKey,
    surahId,
    surahName,
    verseNumber,
    arabic,
    translation,
    lang,
  );
}

/// Valid favourites of a decoded list, first occurrence of each key kept.
List<QuranFavorite> normalizeFavorites(Object? decoded) {
  if (decoded is! List) return const [];
  final seen = <String>{};
  final result = <QuranFavorite>[];
  for (final item in decoded) {
    final favorite = QuranFavorite.fromJson(item);
    if (favorite != null && seen.add(favorite.verseKey)) result.add(favorite);
  }
  return result;
}

/// TX-07: [favorites] with [favorite] removed if its key is present,
/// appended otherwise.
List<QuranFavorite> toggleFavorite(
  List<QuranFavorite> favorites,
  QuranFavorite favorite,
) {
  final present = favorites.any((f) => f.verseKey == favorite.verseKey);
  if (present) {
    return favorites
        .where((f) => f.verseKey != favorite.verseKey)
        .toList(growable: false);
  }
  return [...favorites, favorite];
}

/// [favorites] without [verseKey].
List<QuranFavorite> removeFavorite(
  List<QuranFavorite> favorites,
  String verseKey,
) => favorites.where((f) => f.verseKey != verseKey).toList(growable: false);
