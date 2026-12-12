import 'dart:convert';

import 'package:namaz_vakti/core/api/quran_api_service.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';

/// In-memory [QuranCacheStore].
class InMemoryQuranCacheStore implements QuranCacheStore {
  final Map<String, String> values = {};
  final Map<int, String> surahs = {};

  @override
  String? read(String key) => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<String?> readSurah(int surahId) async => surahs[surahId];

  @override
  Future<void> saveSurah(int surahId, String value) async =>
      surahs[surahId] = value;

  @override
  Future<void> deleteSurah(int surahId) async => surahs.remove(surahId);

  @override
  Future<List<String>> cachedSurahs() async => surahs.values.toList();
}

/// quran.com double: canned payloads, call counters, optional failures.
class FakeQuranApi implements QuranApiService {
  List<Map<String, dynamic>> chapters = chaptersJson();
  Map<int, List<Map<String, dynamic>>> verses = {};
  Map<String, dynamic> randomVerse = verseJson(1, 1);
  List<Map<String, dynamic>> searchResults = [];
  Object? failure;
  int chapterCalls = 0;
  int randomCalls = 0;
  int searchCalls = 0;

  /// Verse URLs by surah (Q7), surah reciters (Q4) and their files (Q5).
  Map<int, Map<String, String>> verseUrls = {};
  List<Map<String, dynamic>> chapterReciters = [];
  List<Map<String, dynamic>> chapterFiles = [];
  List<Map<String, dynamic>> verseReciters = [];

  void _maybeFail() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChapters() async {
    chapterCalls++;
    _maybeFail();
    return chapters;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchVersesByChapter(int id) async {
    _maybeFail();
    return verses[id] ?? const [];
  }

  @override
  Future<Map<String, dynamic>> fetchRandomVerse() async {
    randomCalls++;
    _maybeFail();
    return randomVerse;
  }

  @override
  Future<List<Map<String, dynamic>>> search(String query, int id) async {
    searchCalls++;
    _maybeFail();
    return searchResults;
  }

  @override
  Future<Map<String, String>> fetchChapterAudio(
    int chapterId, {
    int recitationId = 7,
  }) async {
    _maybeFail();
    return verseUrls[chapterId] ?? const {};
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChapterReciters({
    String language = 'en',
  }) async {
    _maybeFail();
    return chapterReciters;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchChapterAudioFiles(int id) async {
    _maybeFail();
    return chapterFiles;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchReciters() async {
    _maybeFail();
    return verseReciters;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The 114 chapters in quran.com form.
List<Map<String, dynamic>> chaptersJson() => [
  for (var id = 1; id <= 114; id++)
    {
      'id': id,
      'name_simple': 'Surah $id',
      'name_arabic': 'سورة $id',
      'verses_count': id == 1 ? 7 : 3,
      'translated_name': {'name': 'Meaning $id'},
      'revelation_place': id.isEven ? 'madinah' : 'makkah',
    },
];

/// One verse with its tr / fr / en translations (resource ids 77, 31, 20).
Map<String, dynamic> verseJson(int surah, int number, {String word = ''}) => {
  'verse_key': '$surah:$number',
  'verse_number': number,
  'text_uthmani': 'آية $number',
  'translations': [
    {'resource_id': 77, 'text': 'tr $surah:$number $word'},
    {'resource_id': 31, 'text': 'fr $surah:$number $word'},
    {'resource_id': 20, 'text': 'en $surah:$number $word'},
  ],
};

List<Map<String, dynamic>> surahJson(int surah, int count) => [
  for (var n = 1; n <= count; n++) verseJson(surah, n),
];

String encode(Object value) => jsonEncode(value);
