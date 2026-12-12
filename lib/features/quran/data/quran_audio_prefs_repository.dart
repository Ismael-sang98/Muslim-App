import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/audio_rules.dart';
import '../domain/full_surah_bookmark.dart';
import 'quran_cache_store.dart';

/// Listening choices kept in `quran_cache` (docs/04 §3.3): the verse and
/// surah reciters and the full-surah bookmark.
class QuranAudioPrefsRepository {
  const QuranAudioPrefsRepository(this._store);

  final QuranCacheStore _store;

  static const String _verseReciterKey = 'selected_reciter';
  static const String _chapterReciterKey = 'selected_chapter_reciter';
  static const String _bookmarkKey = 'full_surah_last_listening_v1';

  int readVerseReciterId() {
    final id = int.tryParse(_store.read(_verseReciterKey) ?? '');
    return id != null && id > 0 ? id : defaultVerseReciterId;
  }

  Future<void> writeVerseReciterId(int id) =>
      _store.write(_verseReciterKey, '$id');

  /// `null` until the user picks one: the first reciter is then used.
  int? readChapterReciterId() {
    final id = int.tryParse(_store.read(_chapterReciterKey) ?? '');
    return id != null && id > 0 ? id : null;
  }

  Future<void> writeChapterReciterId(int id) =>
      _store.write(_chapterReciterKey, '$id');

  /// The saved bookmark; an unreadable entry is deleted.
  FullSurahResumeBookmark? readBookmark() {
    final raw = _store.read(_bookmarkKey);
    if (raw == null) return null;
    Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      json = null;
    }
    final bookmark = FullSurahResumeBookmark.fromJson(json);
    if (bookmark == null) unawaited(_store.delete(_bookmarkKey));
    return bookmark;
  }

  Future<void> writeBookmark(FullSurahResumeBookmark bookmark) =>
      _store.write(_bookmarkKey, jsonEncode(bookmark.toJson()));
}

final quranAudioPrefsRepositoryProvider = Provider<QuranAudioPrefsRepository>(
  (ref) => QuranAudioPrefsRepository(ref.watch(quranCacheStoreProvider)),
);
