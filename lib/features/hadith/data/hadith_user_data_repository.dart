import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/hive/hive_service.dart';
import '../domain/hadith.dart';

/// Reader data of the hadiths (TRD HadithUserDataRepository, docs/04 §3.4):
/// favourites in `hadith_favorites` (`"{edition}#{number}"` → JSON) and the
/// last hadith read per collection in `hadith_progress`. Reads are
/// synchronous (open boxes); an unreadable favourite is skipped, never
/// deleted (user data, DEF-18).
class HadithUserDataRepository {
  const HadithUserDataRepository(this._favorites, this._progress);

  final Box<String> _favorites;
  final Box<String> _progress;

  /// Every favourite, sorted by edition then number.
  List<HadithFavorite> favorites() {
    final result = <HadithFavorite>[];
    for (final key in _favorites.keys.toList()) {
      final raw = _favorites.get(key);
      final favorite = raw == null
          ? null
          : HadithFavorite.fromJson(_decode(raw));
      if (favorite != null) result.add(favorite);
    }
    result.sort(
      (a, b) => a.edition == b.edition
          ? a.number.compareTo(b.number)
          : a.edition.compareTo(b.edition),
    );
    return result;
  }

  bool isFavorite(String edition, int number) =>
      _favorites.containsKey(HadithFavorite.keyFor(edition, number));

  /// Adds [favorite], or removes it when its key is already saved.
  Future<void> toggle(HadithFavorite favorite) =>
      _favorites.containsKey(favorite.key)
      ? _favorites.delete(favorite.key)
      : _favorites.put(favorite.key, jsonEncode(favorite.toJson()));

  /// Number of the last hadith read in [collection], or `null`.
  int? progress(String collection) {
    final raw = _progress.get(collection);
    return raw == null ? null : int.tryParse(raw);
  }

  Future<void> saveProgress(String collection, int number) =>
      _progress.put(collection, '$number');

  static Object? _decode(String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }
}

final hadithUserDataRepositoryProvider = Provider<HadithUserDataRepository>(
  (_) => HadithUserDataRepository(
    HiveService.hadithFavoritesBox,
    HiveService.hadithProgressBox,
  ),
);
