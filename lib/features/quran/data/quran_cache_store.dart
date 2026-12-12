import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/hive/hive_service.dart';

/// Storage of the Quran caches: the `quran_cache` box (small JSON values)
/// and the LRU surah contents of `quran_content_cache` (TX-09, owned by
/// [HiveService]).
abstract interface class QuranCacheStore {
  String? read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);

  /// Cached verses of a surah; a hit refreshes its LRU position.
  Future<String?> readSurah(int surahId);

  /// Stores a surah; the least recently used beyond 18 are evicted.
  Future<void> saveSurah(int surahId, String value);

  Future<void> deleteSurah(int surahId);

  /// Every cached surah payload, for offline search.
  Future<List<String>> cachedSurahs();
}

class HiveQuranCacheStore implements QuranCacheStore {
  const HiveQuranCacheStore();

  static final RegExp _surahKey = RegExp(r'^surah_\d+_v3$');

  @override
  String? read(String key) => HiveService.quranCacheBox.get(key);

  @override
  Future<void> write(String key, String value) =>
      HiveService.quranCacheBox.put(key, value);

  @override
  Future<void> delete(String key) => HiveService.quranCacheBox.delete(key);

  @override
  Future<String?> readSurah(int surahId) =>
      HiveService.readQuranSurahCache(surahId);

  @override
  Future<void> saveSurah(int surahId, String value) =>
      HiveService.saveQuranSurahCache(surahId, value);

  @override
  Future<void> deleteSurah(int surahId) =>
      HiveService.deleteQuranSurahCache(surahId);

  @override
  Future<List<String>> cachedSurahs() async {
    final box = HiveService.quranContentCacheBox;
    final payloads = <String>[];
    for (final key in box.keys.whereType<String>()) {
      if (!_surahKey.hasMatch(key)) continue;
      final value = await box.get(key);
      if (value != null) payloads.add(value);
    }
    return payloads;
  }
}

final quranCacheStoreProvider = Provider<QuranCacheStore>(
  (_) => const HiveQuranCacheStore(),
);
