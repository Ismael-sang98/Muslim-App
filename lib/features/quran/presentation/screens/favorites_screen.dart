import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/favorites_notifier.dart';
import '../../domain/quran_user_data.dart';
import '../quran_navigation.dart';
import '../widgets/entrance_reveal.dart';
import '../widgets/favorite_card.dart';

/// Favourite verses (docs/05 §3 QuranFavorites): each shows the translation
/// saved with it, in its own language (DEF-06). Removal can be undone.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  final RevealWindow _reveal = RevealWindow();

  void _remove(BuildContext context, QuranFavorite favorite, int index) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(favoritesProvider.notifier);
    unawaited(notifier.remove(favorite.verseKey));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.removedFromFavorites),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => unawaited(notifier.restore(favorite, index)),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final favorites = ref.watch(favoritesProvider);
    return AppScaffold(
      body: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          return Column(
            children: [
              AppTopBar.page(title: l10n.favorites),
              Expanded(
                child: favorites.isEmpty
                    ? EmptyState(
                        icon: Icons.bookmarks_outlined,
                        title: l10n.noFavoritesYet,
                        message: l10n.favoritesHint,
                      )
                    : _list(context, favorites),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _list(BuildContext context, List<QuranFavorite> favorites) {
    _reveal.closeAfterFrame();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.space8,
        AppSpacing.screenMargin,
        AppSpacing.space32,
      ),
      itemCount: favorites.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.cardGap),
      itemBuilder: (context, index) {
        final favorite = favorites[index];
        return EntranceReveal(
          key: ValueKey(favorite.verseKey),
          index: index,
          enabled: _reveal.isOpen,
          child: FavoriteCard(
            favorite: favorite,
            onOpen: () => openSurahById(
              context,
              ref,
              favorite.surahId,
              verseNumber: favorite.verseNumber,
            ),
            onRemove: () => _remove(context, favorite, index),
          ),
        );
      },
    );
  }
}
