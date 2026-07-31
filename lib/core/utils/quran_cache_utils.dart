import 'dart:convert';

List<Map<String, dynamic>>? decodeQuranMapList(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return null;
    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList(growable: false);
  } catch (_) {
    return null;
  }
}

Map<String, dynamic>? decodeQuranMap(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return Map<String, dynamic>.from(decoded);
  } catch (_) {
    return null;
  }
}

bool isValidQuranChapters(List<Map<String, dynamic>> chapters) {
  if (chapters.length != 114) return false;
  final ids = <int>{};
  for (final chapter in chapters) {
    final id = chapter['id'];
    final nameArabic = chapter['name_arabic'];
    final nameSimple = chapter['name_simple'];
    final versesCount = chapter['verses_count'];
    if (id is! int ||
        id < 1 ||
        id > 114 ||
        !ids.add(id) ||
        nameArabic is! String ||
        nameArabic.trim().isEmpty ||
        nameSimple is! String ||
        nameSimple.trim().isEmpty ||
        versesCount is! int ||
        versesCount < 3) {
      return false;
    }
  }
  return true;
}

bool isValidQuranVerses(
  List<Map<String, dynamic>> verses,
  int chapterId, {
  int? expectedCount,
}) {
  if (verses.isEmpty ||
      expectedCount != null && verses.length != expectedCount) {
    return false;
  }

  for (var index = 0; index < verses.length; index++) {
    final verse = verses[index];
    final expectedNumber = index + 1;
    if (verse['verse_key'] != '$chapterId:$expectedNumber' ||
        verse['text_uthmani'] is! String ||
        (verse['text_uthmani'] as String).trim().isEmpty) {
      return false;
    }

    final verseNumber = verse['verse_number'];
    if (verseNumber != null && verseNumber != expectedNumber) return false;

    final translations = verse['translations'];
    if (translations is! List || translations.length < 3) return false;
    final validTranslations = translations.where((translation) {
      if (translation is! Map) return false;
      final text = translation['text'];
      return text is String && text.trim().isNotEmpty;
    }).length;
    if (validTranslations < 3) return false;
  }
  return true;
}

bool isValidDailyVerse(Map<String, dynamic> verse) {
  final verseKey = verse['verse_key'];
  final arabic = verse['text_uthmani'];
  final translations = verse['translations'];
  return verseKey is String &&
      RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch(verseKey) &&
      arabic is String &&
      arabic.trim().isNotEmpty &&
      translations is List &&
      translations.isNotEmpty;
}

Map<String, dynamic>? normalizeLastRead(Map<String, dynamic> raw) {
  final surahId = raw['surahId'];
  final surahName = raw['surahName'];
  final savedVerseNumber = raw['verseNumber'];
  final legacyVerseIndex = raw['verseIndex'];
  final verseNumber = savedVerseNumber is int
      ? savedVerseNumber
      : legacyVerseIndex is int
      ? legacyVerseIndex + 1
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

  return {
    'surahId': surahId,
    'surahName': surahName,
    'verseNumber': verseNumber,
    // Kept temporarily so older UI/data consumers remain compatible.
    'verseIndex': verseNumber - 1,
  };
}

List<Map<String, dynamic>> normalizeQuranFavorites(Object? decoded) {
  if (decoded is! List) return const [];
  final result = <Map<String, dynamic>>[];
  final seenKeys = <String>{};

  for (final item in decoded) {
    try {
      final favorite = Map<String, dynamic>.from(item as Map);
      final surahId = favorite['surahId'];
      final verseNumber = favorite['verseNumber'];
      final verseKey = favorite['verseKey'];
      if (surahId is int &&
          surahId >= 1 &&
          surahId <= 114 &&
          verseNumber is int &&
          verseNumber >= 1 &&
          verseKey is String &&
          RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch(verseKey) &&
          seenKeys.add(verseKey)) {
        result.add(favorite);
      }
    } catch (_) {
      // Keep the other valid favorites.
    }
  }
  return result;
}

/// Normalizes an LRU list of cached surahs and keeps only the most recent
/// [limit] valid, unique chapter identifiers.
List<int> boundedSurahCacheOrder(
  Iterable<Object?> current, {
  int? accessedChapterId,
  int limit = 18,
}) {
  if (limit <= 0) return const [];
  final result = <int>[];
  for (final value in current) {
    if (value is! int || value < 1 || value > 114) continue;
    result.remove(value);
    result.add(value);
  }
  if (accessedChapterId != null &&
      accessedChapterId >= 1 &&
      accessedChapterId <= 114) {
    result.remove(accessedChapterId);
    result.add(accessedChapterId);
  }
  if (result.length <= limit) return result;
  return result.sublist(result.length - limit);
}
