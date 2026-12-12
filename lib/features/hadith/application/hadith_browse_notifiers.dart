import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/hadith_user_data_repository.dart';
import '../domain/hadith.dart';
import '../domain/hadith_rules.dart';

/// Collection shown by the hadith screen.
class HadithCollectionNotifier extends Notifier<String> {
  @override
  String build() => defaultHadithCollection;

  void select(String collection) => state = collection;
}

final hadithCollectionProvider =
    NotifierProvider<HadithCollectionNotifier, String>(
      HadithCollectionNotifier.new,
    );

/// Search typed in the hadith screen (text or number).
class HadithQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void update(String query) => state = query;

  void clear() => state = '';
}

final hadithQueryProvider = NotifierProvider<HadithQueryNotifier, String>(
  HadithQueryNotifier.new,
);

/// Whether the hadith screen lists the favourites instead of a collection.
class HadithShowFavoritesNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void show(bool favorites) => state = favorites;
}

final hadithShowFavoritesProvider =
    NotifierProvider<HadithShowFavoritesNotifier, bool>(
      HadithShowFavoritesNotifier.new,
    );

/// Size of the hadith texts, kept for the session.
class HadithFontSizeNotifier extends Notifier<double> {
  @override
  double build() => HadithFontSize.initial;

  void increase() => state = HadithFontSize.clamp(state + HadithFontSize.step);

  void decrease() => state = HadithFontSize.clamp(state - HadithFontSize.step);
}

final hadithFontSizeProvider = NotifierProvider<HadithFontSizeNotifier, double>(
  HadithFontSizeNotifier.new,
);

/// Saved hadiths (PRD M12, docs/04 `hadith_favorites`).
class HadithFavoritesNotifier extends Notifier<List<HadithFavorite>> {
  @override
  List<HadithFavorite> build() =>
      ref.watch(hadithUserDataRepositoryProvider).favorites();

  /// Adds or removes [favorite], under its own edition (DEF-05).
  Future<void> toggle(HadithFavorite favorite) async {
    final repository = ref.read(hadithUserDataRepositoryProvider);
    await repository.toggle(favorite);
    state = repository.favorites();
  }
}

final hadithFavoritesProvider =
    NotifierProvider<HadithFavoritesNotifier, List<HadithFavorite>>(
      HadithFavoritesNotifier.new,
    );

/// Last hadith read in a collection; numbers are shared by the languages.
class HadithProgressNotifier extends FamilyNotifier<int?, String> {
  @override
  int? build(String collection) =>
      ref.watch(hadithUserDataRepositoryProvider).progress(collection);

  Future<void> save(int number) async {
    if (state == number) return;
    state = number;
    await ref.read(hadithUserDataRepositoryProvider).saveProgress(arg, number);
  }
}

final hadithProgressProvider =
    NotifierProvider.family<HadithProgressNotifier, int?, String>(
      HadithProgressNotifier.new,
    );
