import 'dart:convert';

import '../domain/surah.dart';
import '../domain/verse.dart';

/// JSON decoding, cache validation (PRD §5.10) and mapping of quran.com
/// payloads. The cache keeps the raw API JSON (docs/04 §3.3–3.4).
abstract final class QuranCodec {
  static List<Map<String, dynamic>>? decodeList(String? raw) {
    if (raw == null) return null;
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

  static Map<String, dynamic>? decodeMap(String? raw) {
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  /// Exactly 114 unique ids in [1, 114], non-empty names, ≥ 3 verses.
  static bool isValidChapters(List<Map<String, dynamic>> chapters) {
    if (chapters.length != 114) return false;
    final ids = <int>{};
    for (final chapter in chapters) {
      final id = chapter['id'];
      final versesCount = chapter['verses_count'];
      if (id is! int ||
          id < 1 ||
          id > 114 ||
          !ids.add(id) ||
          !_nonEmpty(chapter['name_arabic']) ||
          !_nonEmpty(chapter['name_simple']) ||
          versesCount is! int ||
          versesCount < 3) {
        return false;
      }
    }
    return true;
  }

  /// Keys `"s:1"…"s:n"` in order, non-empty Arabic, ≥ 3 non-empty
  /// translations each, and [expectedCount] verses when known.
  static bool isValidVerses(
    List<Map<String, dynamic>> verses,
    int surahId, {
    int? expectedCount,
  }) {
    if (verses.isEmpty) return false;
    if (expectedCount != null && verses.length != expectedCount) return false;
    for (var index = 0; index < verses.length; index++) {
      final verse = verses[index];
      final number = index + 1;
      if (verse['verse_key'] != '$surahId:$number' ||
          !_nonEmpty(verse['text_uthmani'])) {
        return false;
      }
      final storedNumber = verse['verse_number'];
      if (storedNumber != null && storedNumber != number) return false;
      final translations = verse['translations'];
      if (translations is! List) return false;
      final filled = translations
          .where((t) => t is Map && _nonEmpty(t['text']))
          .length;
      if (filled < 3) return false;
    }
    return true;
  }

  /// Key `^\d{1,3}:\d{1,3}$`, non-empty Arabic, ≥ 1 translation.
  static bool isValidDailyVerse(Map<String, dynamic> verse) {
    final key = verse['verse_key'];
    final translations = verse['translations'];
    return key is String &&
        RegExp(r'^\d{1,3}:\d{1,3}$').hasMatch(key) &&
        _nonEmpty(verse['text_uthmani']) &&
        translations is List &&
        translations.isNotEmpty;
  }

  static Surah surah(Map<String, dynamic> json) {
    final translated = json['translated_name'];
    return Surah(
      id: json['id'] as int,
      nameSimple: json['name_simple'] as String,
      nameArabic: json['name_arabic'] as String,
      versesCount: json['verses_count'] as int,
      translatedName: translated is Map && translated['name'] is String
          ? translated['name'] as String
          : '',
      meaningLanguage: translated is Map
          ? _languageCode(translated['language_name'])
          : 'en',
      revelationPlace: RevelationPlace.fromApi(json['revelation_place']),
    );
  }

  /// quran.com `language_name` → app language code; the API defaults to
  /// English when no language is requested.
  static String _languageCode(Object? name) => switch (name) {
    'turkish' => 'tr',
    'french' => 'fr',
    _ => 'en',
  };

  /// A cached/API verse; `/search` results carry the Arabic in `text`.
  static Verse? verse(Map<String, dynamic> json) {
    final key = json['verse_key'];
    if (key is! String || !key.contains(':')) return null;
    final number = json['verse_number'];
    final arabic = json['text_uthmani'] ?? json['text'];
    return Verse(
      verseKey: key,
      verseNumber: number is int
          ? number
          : int.tryParse(key.split(':').last) ?? 0,
      arabic: arabic is String ? cleanTranslation(arabic) : '',
      translations: _translations(json['translations']),
    );
  }

  static List<Verse> verses(Iterable<Map<String, dynamic>> json) => [
    for (final item in json) ?verse(item),
  ];

  static List<VerseTranslation> _translations(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map && item['text'] is String)
          VerseTranslation(
            text: item['text'] as String,
            resourceId: (item['resource_id'] as num?)?.toInt(),
          ),
    ];
  }

  static bool _nonEmpty(Object? value) =>
      value is String && value.trim().isNotEmpty;
}
