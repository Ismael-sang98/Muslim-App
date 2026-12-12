import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/hadith_editions.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../application/hadith_edition_notifier.dart';
import '../widgets/collection_chips.dart';
import '../widgets/hadith_download_progress.dart';
import '../widgets/hadith_favorites_list.dart';
import '../widgets/hadith_list.dart';
import '../widgets/hadith_search_bar.dart';
import '../widgets/hadith_sheets.dart';

/// HadithHome (docs/03, docs/05 §3): search, collection chips and the
/// hadiths of the chosen collection, or the favourites. Open it with
/// `openHadithHome`, which sets the initial collection and search.
class HadithScreen extends ConsumerStatefulWidget {
  const HadithScreen({super.key});

  @override
  ConsumerState<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends ConsumerState<HadithScreen> {
  late final TextEditingController _search = TextEditingController(
    text: ref.read(hadithQueryProvider),
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  HadithEditionKey _key() => (
    lang: ref.read(hadithLanguageProvider),
    collection: ref.read(hadithCollectionProvider),
  );

  void _textSize() {
    final view = ref.read(hadithEditionProvider(_key())).valueOrNull;
    final hadiths = view?.index.hadiths ?? const [];
    unawaited(
      showHadithTextSize(
        context,
        sample: hadiths.isEmpty ? null : hadiths.first.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      AppScaffold(body: Builder(builder: _body));

  /// Under the scaffold, so the palette is the user's theme (ADR 0003).
  Widget _body(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final collection = ref.watch(hadithCollectionProvider);
    final lang = ref.watch(hadithLanguageProvider);
    final showFavorites = ref.watch(hadithShowFavoritesProvider);
    final duration = AppMotion.of(context, AppMotion.standard);
    final HadithEditionKey key = (lang: lang, collection: collection);
    return Column(
      children: [
        AppTopBar.page(
          title: l10n.hadith,
          subtitle: showFavorites
              ? l10n.favorites
              : hadithCollectionNames[collection],
          actions: [
            IconButton(
              tooltip: l10n.textSize,
              onPressed: _textSize,
              icon: Icon(Icons.format_size_rounded, color: palette.textPrimary),
            ),
            IconButton(
              tooltip: showFavorites ? l10n.hadithCollections : l10n.favorites,
              isSelected: showFavorites,
              onPressed: () => ref
                  .read(hadithShowFavoritesProvider.notifier)
                  .show(!showFavorites),
              icon: Icon(
                Icons.star_outline_rounded,
                color: palette.textPrimary,
              ),
              selectedIcon: Icon(
                Icons.star_rounded,
                color: palette.accentPositive,
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.emphasizedCurve,
          alignment: Alignment.topCenter,
          child: showFavorites
              ? const SizedBox(width: double.infinity)
              : Column(
                  children: [
                    HadithSearchBar(controller: _search),
                    const SizedBox(height: AppSpacing.space12),
                    const CollectionChips(),
                    const SizedBox(height: AppSpacing.space4),
                  ],
                ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: duration,
            switchInCurve: AppMotion.curve,
            switchOutCurve: AppMotion.exitCurve,
            transitionBuilder: (child, animation) =>
                AppMotion.fadeSlideTransition(
                  animation: animation,
                  child: child,
                ),
            child: showFavorites
                ? const HadithFavoritesList(key: ValueKey('favorites'))
                : _EditionBody(key: ValueKey(key), editionKey: key),
          ),
        ),
      ],
    );
  }
}

class _EditionBody extends ConsumerWidget {
  const _EditionBody({super.key, required this.editionKey});

  final HadithEditionKey editionKey;

  static const int _skeletonCount = 4;
  static const double _skeletonHeight = AppSpacing.space96 + AppSpacing.space40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final edition = ref.watch(hadithEditionProvider(editionKey));
    return switch (edition) {
      AsyncData(:final value) => HadithList(
        editionKey: editionKey,
        view: value,
      ),
      AsyncError(:final error) => ErrorState(
        error: error,
        onRetry: () => ref.invalidate(hadithEditionProvider(editionKey)),
      ),
      // Clipped rather than squeezed on short screens.
      _ => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.space8,
          AppSpacing.screenMargin,
          0,
        ),
        child: Column(
          children: [
            HadithDownloadProgress(editionKey: editionKey),
            LoadingSkeleton.list(
              count: _skeletonCount,
              height: _skeletonHeight,
            ),
          ],
        ),
      ),
    };
  }
}
