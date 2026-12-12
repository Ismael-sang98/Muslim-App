import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/quran_user_data_repository.dart';
import '../domain/quran_user_data.dart';
import '../domain/verse.dart';

/// Favourite verses (PRD M9.6–9.7, TX-07).
class FavoritesNotifier extends Notifier<List<QuranFavorite>> {
  @override
  List<QuranFavorite> build() =>
      ref.watch(quranUserDataRepositoryProvider).readFavorites();

  bool isFavorite(String verseKey) =>
      state.any((favorite) => favorite.verseKey == verseKey);

  /// TX-07: read → normalise → toggle → write the whole list. The stored
  /// translation is the one of [lang], the current language (DEF-06).
  Future<void> toggle({
    required Verse verse,
    required String surahName,
    required String lang,
  }) {
    final repository = ref.read(quranUserDataRepositoryProvider);
    final favorite = QuranFavorite(
      surahId: verse.surahId,
      surahName: surahName,
      verseNumber: verse.verseNumber,
      verseKey: verse.verseKey,
      arabic: verse.arabic,
      translation: verse.translationIn(lang),
      lang: lang,
    );
    return _write(toggleFavorite(repository.readFavorites(), favorite));
  }

  Future<void> remove(String verseKey) => _write(
    removeFavorite(
      ref.read(quranUserDataRepositoryProvider).readFavorites(),
      verseKey,
    ),
  );

  /// Puts back a favourite removed by mistake, at its former [index].
  Future<void> restore(QuranFavorite favorite, int index) {
    final current = ref.read(quranUserDataRepositoryProvider).readFavorites();
    if (current.any((f) => f.verseKey == favorite.verseKey)) {
      return Future.value();
    }
    return _write(
      [...current]..insert(index.clamp(0, current.length), favorite),
    );
  }

  Future<void> _write(List<QuranFavorite> favorites) async {
    state = favorites;
    await ref.read(quranUserDataRepositoryProvider).writeFavorites(favorites);
  }
}

final favoritesProvider =
    NotifierProvider<FavoritesNotifier, List<QuranFavorite>>(
      FavoritesNotifier.new,
    );
