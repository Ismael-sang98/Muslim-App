import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/api/quran_api_service.dart';
import '../../../core/config/quran_translation_id.dart';
import '../../../core/log/app_log.dart';
import '../../../core/utils/turkish_text.dart';
import '../domain/surah.dart';
import '../domain/verse.dart';
import 'quran_cache_store.dart';
import 'quran_codec.dart';

/// Quran text: chapters, surah verses (LRU cache, TX-09), verse of the day
/// and search with an offline fallback (PRD M9, §5.10–5.12).
class QuranRepository {
  QuranRepository(this._api, this._store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final QuranApiService _api;
  final QuranCacheStore _store;
  final DateTime Function() _now;

  static const String _chaptersKey = 'chapters';
  static const String _chaptersAtKey = 'chapters_cached_at';
  static const String _dailyVerseKey = 'daily_verse';
  static const Duration chaptersMaxAge = Duration(days: 30);
  static const int searchLimit = 20;
  static const String _log = 'QuranRepository';

  /// The 114 surahs, cache first. A valid cache older than 30 days (or
  /// without a date) is refreshed silently in the background.
  Future<List<Surah>> chapters() async {
    final cached = QuranCodec.decodeList(_store.read(_chaptersKey));
    if (cached != null && QuranCodec.isValidChapters(cached)) {
      final cachedAt = DateTime.tryParse(_store.read(_chaptersAtKey) ?? '');
      if (cachedAt == null || _now().difference(cachedAt) >= chaptersMaxAge) {
        unawaited(_refreshChapters());
      }
      return _surahs(cached);
    }
    if (cached != null || _store.read(_chaptersKey) != null) {
      await _store.delete(_chaptersKey);
    }
    return _surahs(await _fetchChapters());
  }

  /// Verses of [surahId]; [expectedCount] is its `verses_count` when known.
  Future<List<Verse>> surahVerses(int surahId, {int? expectedCount}) async {
    final cached = QuranCodec.decodeList(await _store.readSurah(surahId));
    if (cached != null) {
      if (QuranCodec.isValidVerses(
        cached,
        surahId,
        expectedCount: expectedCount,
      )) {
        return QuranCodec.verses(cached);
      }
      await _store.deleteSurah(surahId);
    }
    final fetched = await _api.fetchVersesByChapter(surahId);
    if (!QuranCodec.isValidVerses(
      fetched,
      surahId,
      expectedCount: expectedCount,
    )) {
      throw const ApiException(AppErrorCode.quranPayloadInvalid);
    }
    try {
      await _store.saveSurah(surahId, jsonEncode(fetched));
    } catch (error) {
      // Valid network data stays readable for this session.
      AppLog.w('surah cache write failed', name: _log, error: error);
    }
    return QuranCodec.verses(fetched);
  }

  /// One random verse per local day (PRD §5.11); the previous one when the
  /// draw fails, `null` when there is none.
  Future<Verse?> dailyVerse() async {
    final today = _dayKey(_now());
    Map<String, dynamic>? fallback;
    final cached = QuranCodec.decodeMap(_store.read(_dailyVerseKey));
    final cachedVerse = cached?['verse'];
    if (cachedVerse is Map &&
        QuranCodec.isValidDailyVerse(Map<String, dynamic>.from(cachedVerse))) {
      fallback = Map<String, dynamic>.from(cachedVerse);
      if (cached?['date'] == today) return QuranCodec.verse(fallback);
    } else if (cached != null || _store.read(_dailyVerseKey) != null) {
      await _store.delete(_dailyVerseKey);
    }
    try {
      final verse = await _api.fetchRandomVerse();
      if (!QuranCodec.isValidDailyVerse(verse)) {
        return fallback == null ? null : QuranCodec.verse(fallback);
      }
      await _store.write(
        _dailyVerseKey,
        jsonEncode({'date': today, 'verse': verse}),
      );
      return QuranCodec.verse(verse);
    } catch (error) {
      AppLog.w('daily verse draw failed', name: _log, error: error);
      return fallback == null ? null : QuranCodec.verse(fallback);
    }
  }

  /// Verses matching [query] in [lang] (20 at most); the cached surahs are
  /// searched when the API is unreachable.
  Future<List<Verse>> search(String query, String lang) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    try {
      final results = await _api.search(
        trimmed,
        QuranTranslationId.forLanguage(lang),
      );
      return QuranCodec.verses(results);
    } catch (error) {
      AppLog.w('online search failed, using cache', name: _log, error: error);
      return searchOffline(trimmed, lang);
    }
  }

  /// [query] in the translation ([lang]) or the Arabic of cached surahs.
  Future<List<Verse>> searchOffline(String query, String lang) async {
    final key = searchKey(query.trim());
    if (key.isEmpty) return const [];
    final results = <Verse>[];
    for (final payload in await _store.cachedSurahs()) {
      final verses = QuranCodec.decodeList(payload);
      if (verses == null) continue;
      for (final verse in QuranCodec.verses(verses)) {
        final matches =
            searchKey(verse.translationIn(lang)).contains(key) ||
            verse.arabic.contains(query.trim());
        if (!matches) continue;
        results.add(verse);
        if (results.length == searchLimit) return results;
      }
    }
    return results;
  }

  Future<List<Map<String, dynamic>>> _fetchChapters() async {
    final chapters = await _api.fetchChapters();
    if (!QuranCodec.isValidChapters(chapters)) {
      throw const ApiException(AppErrorCode.quranPayloadInvalid);
    }
    await _store.write(_chaptersKey, jsonEncode(chapters));
    await _store.write(_chaptersAtKey, _now().toIso8601String());
    return chapters;
  }

  Future<void> _refreshChapters() async {
    try {
      await _fetchChapters();
    } catch (error) {
      // The valid cached list stays in use.
      AppLog.w('chapters refresh failed', name: _log, error: error);
    }
  }

  static List<Surah> _surahs(List<Map<String, dynamic>> json) =>
      json.map(QuranCodec.surah).toList(growable: false);

  static String _dayKey(DateTime date) =>
      '${date.year}-${_two(date.month)}-${_two(date.day)}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}

final quranRepositoryProvider = Provider<QuranRepository>(
  (ref) => QuranRepository(
    ref.watch(quranApiServiceProvider),
    ref.watch(quranCacheStoreProvider),
  ),
);
