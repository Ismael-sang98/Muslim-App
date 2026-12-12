import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../quran/presentation/widgets/entrance_reveal.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../hadith_navigation.dart';
import 'hadith_card.dart';

/// Saved hadiths of every collection and language. Each opens in the
/// reader with its own edition, as do its neighbours (DEF-05).
class HadithFavoritesList extends ConsumerStatefulWidget {
  const HadithFavoritesList({super.key});

  @override
  ConsumerState<HadithFavoritesList> createState() =>
      _HadithFavoritesListState();
}

class _HadithFavoritesListState extends ConsumerState<HadithFavoritesList> {
  final RevealWindow _reveal = RevealWindow();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(hadithFavoritesProvider);
    if (favorites.isEmpty) {
      return EmptyState(
        icon: Icons.star_outline_rounded,
        title: l10n.noFavoriteHadith,
        message: l10n.favoriteHadithHint,
      );
    }
    final pages = [for (final favorite in favorites) favorite.toPage()];
    _reveal.closeAfterFrame();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.space8,
        AppSpacing.screenMargin,
        AppSpacing.space32,
      ),
      itemCount: pages.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.cardGap),
      itemBuilder: (context, index) {
        final page = pages[index];
        return EntranceReveal(
          key: ValueKey(favorites[index].key),
          index: index,
          enabled: _reveal.isOpen,
          child: HadithCard(
            page: page,
            caption: page.collectionName,
            onOpen: () => unawaited(
              openHadithReader(context, pages: pages, initialIndex: index),
            ),
          ),
        );
      },
    );
  }
}
