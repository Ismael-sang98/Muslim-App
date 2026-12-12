import 'dart:async';
import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../utils/quran_cache_utils.dart';
import 'hive_box_opener.dart';
import 'models/settings_model.dart';
import 'models/horaires_jour_model.dart';
import 'models/prayer_cache_model.dart';

class HiveService {
  static const String _settingsBoxName = 'settings';
  static const String _cacheBoxName = 'prayer_cache';

  static const String _quranCacheBoxName = 'quran_cache';
  static const String _quranContentCacheBoxName = 'quran_content_cache';
  static const String _quranContentLruKey = '__surah_content_lru_v1';
  static const String _quranContentEvictionsKey = '__surah_evictions_v1';
  static const int quranSurahCacheLimit = 18;
  static const String _hadithCacheBoxName = 'hadith_cache';
  static const String _hadithFavoritesBoxName = 'hadith_favorites';
  static const String _hadithProgressBoxName = 'hadith_progress';

  // Bump when the cached hadith JSON shape changes (e.g. adding sections),
  // so stale entries are cleared automatically on the next launch.
  static const String _hadithSchemaKey = '__schema__';
  static const String _hadithSchemaVersion = '2';

  static Future<void> init() async {
    await Hive.initFlutter();
    // Registration order MUST match typeId order: 0, 1, 2
    Hive.registerAdapter(SettingsModelAdapter());
    Hive.registerAdapter(HorairesJourModelAdapter());
    Hive.registerAdapter(PrayerCacheModelAdapter());
    await openBoxes();
  }

  /// Opens every box (Hive must be initialised and adapters registered),
  /// applying the corruption policy of docs/04_DATABASE_SCHEMA.md §5.
  ///
  /// Throws `HIVE_BOX_UNREADABLE` when a user-data box cannot be opened.
  static Future<void> openBoxes() async {
    await HiveBoxOpener.userData<SettingsModel>(_settingsBoxName);
    await HiveBoxOpener.userData<PrayerCacheModel>(_cacheBoxName);
    final quranBox = await HiveBoxOpener.cache<String>(_quranCacheBoxName);
    final quranContentBox = await HiveBoxOpener.lazyCache<String>(
      _quranContentCacheBoxName,
    );
    await _prepareQuranContentCache(quranBox, quranContentBox);
    // Lazy: an edition is several megabytes, only the one read is loaded
    // into memory (DEF-16).
    final hadithBox = await HiveBoxOpener.lazyCache<String>(
      _hadithCacheBoxName,
    );
    await HiveBoxOpener.userData<String>(_hadithFavoritesBoxName);
    await HiveBoxOpener.userData<String>(_hadithProgressBoxName);

    // Drop stale hadith cache when the stored schema is outdated.
    if (await hadithBox.get(_hadithSchemaKey) != _hadithSchemaVersion) {
      await hadithBox.clear();
      await hadithBox.put(_hadithSchemaKey, _hadithSchemaVersion);
    }
  }

  static Box<SettingsModel> get settingsBox =>
      Hive.box<SettingsModel>(_settingsBoxName);

  static Box<PrayerCacheModel> get cacheBox =>
      Hive.box<PrayerCacheModel>(_cacheBoxName);

  static SettingsModel getOrCreateSettings() {
    final box = settingsBox;
    if (box.isEmpty) {
      final defaults = SettingsModel.defaults();
      unawaited(box.put(0, defaults));
      return defaults;
    }
    return box.getAt(0)!;
  }

  static Future<void> saveCache(PrayerCacheModel cache) async {
    final key = PrayerCacheModel.keyFor(cache.villeId, cache.moisAnnee);
    await cacheBox.put(key, cache);
  }

  static PrayerCacheModel? getCache(String villeId, String moisAnnee) {
    final key = PrayerCacheModel.keyFor(villeId, moisAnnee);
    return cacheBox.get(key);
  }

  static List<PrayerCacheModel> getCachesForCity(String villeId) {
    final result = <PrayerCacheModel>[];
    for (final cache in cacheBox.values) {
      try {
        if (cache.villeId == villeId) result.add(cache);
      } catch (_) {
        // Ignore a damaged entry; valid monthly caches remain usable.
      }
    }
    return result;
  }

  static Future<void> clearCache() async {
    await cacheBox.clear();
  }

  static Box<String> get quranCacheBox => Hive.box<String>(_quranCacheBoxName);

  static LazyBox<String> get quranContentCacheBox =>
      Hive.lazyBox<String>(_quranContentCacheBoxName);

  static Future<String?> readQuranSurahCache(int chapterId) async {
    if (chapterId < 1 || chapterId > 114) return null;
    final value = await quranContentCacheBox.get(_surahContentKey(chapterId));
    if (value != null) await _touchQuranSurahCache(chapterId);
    return value;
  }

  static Future<void> saveQuranSurahCache(int chapterId, String value) async {
    if (chapterId < 1 || chapterId > 114 || value.isEmpty) return;
    await quranContentCacheBox.put(_surahContentKey(chapterId), value);
    await _touchQuranSurahCache(chapterId);
  }

  static Future<void> deleteQuranSurahCache(int chapterId) async {
    if (chapterId < 1 || chapterId > 114) return;
    await quranContentCacheBox.delete(_surahContentKey(chapterId));
    final order = _readQuranContentOrder()
      ..removeWhere((id) => id == chapterId);
    await quranCacheBox.put(_quranContentLruKey, jsonEncode(order));
    await _recordQuranContentEvictions(1);
  }

  static LazyBox<String> get hadithCacheBox =>
      Hive.lazyBox<String>(_hadithCacheBoxName);

  static Box<String> get hadithFavoritesBox =>
      Hive.box<String>(_hadithFavoritesBoxName);

  static Box<String> get hadithProgressBox =>
      Hive.box<String>(_hadithProgressBoxName);

  static String _surahContentKey(int chapterId) => 'surah_${chapterId}_v3';

  static int? _chapterIdFromSurahContentKey(Object? key) {
    if (key is! String) return null;
    final match = RegExp(r'^surah_(\d+)_v3$').firstMatch(key);
    final chapterId = int.tryParse(match?.group(1) ?? '');
    return chapterId != null && chapterId >= 1 && chapterId <= 114
        ? chapterId
        : null;
  }

  static List<int> _readQuranContentOrder() {
    final raw = quranCacheBox.get(_quranContentLruKey);
    if (raw == null) return <int>[];
    try {
      final decoded = jsonDecode(raw);
      return decoded is List
          ? boundedSurahCacheOrder(decoded, limit: quranSurahCacheLimit)
          : <int>[];
    } catch (_) {
      return <int>[];
    }
  }

  static Future<void> _touchQuranSurahCache(int chapterId) async {
    final previous = _readQuranContentOrder();
    final updated = boundedSurahCacheOrder(
      previous,
      accessedChapterId: chapterId,
      limit: quranSurahCacheLimit,
    );
    final retained = updated.toSet();
    var evicted = 0;
    for (final oldChapterId in previous) {
      if (retained.contains(oldChapterId)) continue;
      await quranContentCacheBox.delete(_surahContentKey(oldChapterId));
      evicted++;
    }
    await quranCacheBox.put(_quranContentLruKey, jsonEncode(updated));
    if (evicted > 0) await _recordQuranContentEvictions(evicted);
  }

  static Future<void> _recordQuranContentEvictions(int count) async {
    if (count <= 0) return;
    final previous =
        int.tryParse(quranCacheBox.get(_quranContentEvictionsKey) ?? '') ?? 0;
    final total = previous + count;
    if (total < 6) {
      await quranCacheBox.put(_quranContentEvictionsKey, total.toString());
      return;
    }
    await quranCacheBox.put(_quranContentEvictionsKey, '0');
    await quranContentCacheBox.compact();
  }

  static Future<void> _prepareQuranContentCache(
    Box<String> quranBox,
    LazyBox<String> contentBox,
  ) async {
    List<int> order;
    try {
      final raw = quranBox.get(_quranContentLruKey);
      final decoded = raw == null ? const <Object?>[] : jsonDecode(raw);
      order = decoded is List
          ? boundedSurahCacheOrder(decoded, limit: 114)
          : <int>[];
    } catch (_) {
      order = <int>[];
    }

    for (final key in contentBox.keys) {
      final chapterId = _chapterIdFromSurahContentKey(key);
      if (chapterId == null || order.contains(chapterId)) continue;
      order = boundedSurahCacheOrder(
        order,
        accessedChapterId: chapterId,
        limit: 114,
      );
    }

    final legacyKeys = quranBox.keys
        .where((key) => _chapterIdFromSurahContentKey(key) != null)
        .toList();
    for (final key in legacyKeys) {
      final chapterId = _chapterIdFromSurahContentKey(key)!;
      final value = quranBox.get(key);
      if (value == null || value.isEmpty) continue;
      order = boundedSurahCacheOrder(
        order,
        accessedChapterId: chapterId,
        limit: 114,
      );
    }

    final bounded = boundedSurahCacheOrder(order, limit: quranSurahCacheLimit);
    final retained = bounded.toSet();
    var migrated = 0;
    for (final key in legacyKeys) {
      final chapterId = _chapterIdFromSurahContentKey(key)!;
      final value = quranBox.get(key);
      if (retained.contains(chapterId) && value != null && value.isNotEmpty) {
        await contentBox.put(key, value);
      }
      await quranBox.delete(key);
      migrated++;
    }

    var evicted = 0;
    for (final key in contentBox.keys.toList()) {
      final chapterId = _chapterIdFromSurahContentKey(key);
      if (chapterId == null || retained.contains(chapterId)) continue;
      await contentBox.delete(key);
      evicted++;
    }
    await quranBox.put(_quranContentLruKey, jsonEncode(bounded));
    await quranBox.put(_quranContentEvictionsKey, '0');
    if (migrated > 0) await quranBox.compact();
    if (evicted > 0) await contentBox.compact();
  }
}
