import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/quran_user_data.dart';
import '../domain/reading_rules.dart';
import 'quran_cache_store.dart';

/// Reader data kept in `quran_cache`: last read, favourites (TX-07) and
/// the Arabic text size (docs/04 §3.3). Reads are synchronous (open box).
class QuranUserDataRepository {
  const QuranUserDataRepository(this._store);

  final QuranCacheStore _store;

  static const String _lastReadKey = 'last_read';
  static const String _favoritesKey = 'favorites';
  static const String _fontSizeKey = 'arabic_font_size';

  /// The saved position; an unusable entry is deleted, a legacy one
  /// rewritten in the current form.
  LastRead? readLastRead() {
    final raw = _store.read(_lastReadKey);
    if (raw == null) return null;
    final decoded = _decode(raw);
    final lastRead = LastRead.fromJson(decoded);
    if (lastRead == null) {
      unawaited(_store.delete(_lastReadKey));
      return null;
    }
    final normalized = jsonEncode(lastRead.toJson());
    if (jsonEncode(decoded) != normalized) {
      unawaited(_store.write(_lastReadKey, normalized));
    }
    return lastRead;
  }

  Future<void> saveLastRead(LastRead lastRead) =>
      _store.write(_lastReadKey, jsonEncode(lastRead.toJson()));

  /// TX-07 read + normalise: duplicates and invalid entries are dropped and
  /// the cleaned list written back; unreadable JSON clears the key.
  List<QuranFavorite> readFavorites() {
    final raw = _store.read(_favoritesKey);
    if (raw == null) return const [];
    final decoded = _decode(raw);
    if (decoded is! List) {
      unawaited(_store.delete(_favoritesKey));
      return const [];
    }
    final favorites = normalizeFavorites(decoded);
    final normalized = _encodeFavorites(favorites);
    if (jsonEncode(decoded) != normalized) {
      unawaited(_store.write(_favoritesKey, normalized));
    }
    return favorites;
  }

  /// Writes the whole list in one `put` (TX-07).
  Future<void> writeFavorites(List<QuranFavorite> favorites) =>
      _store.write(_favoritesKey, _encodeFavorites(favorites));

  double readArabicFontSize() =>
      ArabicFontSize.parse(_store.read(_fontSizeKey));

  Future<void> writeArabicFontSize(double size) =>
      _store.write(_fontSizeKey, size.toString());

  static String _encodeFavorites(List<QuranFavorite> favorites) =>
      jsonEncode([for (final favorite in favorites) favorite.toJson()]);

  static Object? _decode(String raw) {
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }
}

final quranUserDataRepositoryProvider = Provider<QuranUserDataRepository>(
  (ref) => QuranUserDataRepository(ref.watch(quranCacheStoreProvider)),
);
