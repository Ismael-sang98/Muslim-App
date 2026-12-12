import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/quran_api_service.dart';
import '../../../core/log/app_log.dart';
import '../domain/audio_catalog.dart';
import 'quran_audio_codec.dart';
import 'quran_cache_store.dart';
import 'quran_codec.dart';

/// Audio catalogue of quran.com (docs/02 §4): surah reciters and their
/// files, with the last good answer cached for offline use (docs/04 §3.3),
/// verse reciters and verse URLs.
class QuranAudioCatalogRepository {
  const QuranAudioCatalogRepository(this._api, this._store);

  final QuranApiService _api;
  final QuranCacheStore _store;

  static const String _log = 'QuranAudioCatalog';

  /// Surah reciters named in [lang]; the cached list when offline.
  Future<List<ChapterReciter>> chapterReciters(String lang) async {
    final raw = await _cachedFetch(
      'chapter_reciters_$lang',
      () => _api.fetchChapterReciters(language: lang),
    );
    return QuranAudioCodec.chapterReciters(raw);
  }

  /// The complete-surah files of [reciterId]; the cached list when offline.
  Future<List<ChapterAudioFile>> chapterAudioFiles(int reciterId) async {
    final raw = await _cachedFetch(
      'chapter_audio_files_$reciterId',
      () => _api.fetchChapterAudioFiles(reciterId),
    );
    return QuranAudioCodec.chapterAudioFiles(raw);
  }

  Future<List<VerseReciter>> verseReciters() async =>
      QuranAudioCodec.verseReciters(await _api.fetchReciters());

  /// Absolute verse URLs of [chapterId] keyed by verse key (Q7).
  Future<Map<String, String>> verseAudioUrls(int recitationId, int chapterId) =>
      _api.fetchChapterAudio(chapterId, recitationId: recitationId);

  /// A non-empty answer replaces the cache; any failure falls back to a
  /// non-empty cache, otherwise it is rethrown.
  Future<List<Map<String, dynamic>>> _cachedFetch(
    String key,
    Future<List<Map<String, dynamic>>> Function() fetch,
  ) async {
    try {
      final fresh = await fetch();
      if (fresh.isNotEmpty) await _store.write(key, jsonEncode(fresh));
      return fresh;
    } catch (error) {
      final cached = QuranCodec.decodeList(_store.read(key));
      if (cached == null || cached.isEmpty) rethrow;
      AppLog.w('audio catalogue offline, using cache', name: _log);
      return cached;
    }
  }
}

final quranAudioCatalogRepositoryProvider =
    Provider<QuranAudioCatalogRepository>(
      (ref) => QuranAudioCatalogRepository(
        ref.watch(quranApiServiceProvider),
        ref.watch(quranCacheStoreProvider),
      ),
    );
