import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/quran_providers.dart';
import '../../domain/surah.dart';
import '../quran_navigation.dart';
import 'entrance_reveal.dart';

/// The 30 juz in 3 columns (PRD M9.2): a tap opens the surah the juz starts
/// with.
class JuzGridSliver extends ConsumerStatefulWidget {
  const JuzGridSliver({super.key});

  @override
  ConsumerState<JuzGridSliver> createState() => _JuzGridSliverState();
}

class _JuzGridSliverState extends ConsumerState<JuzGridSliver> {
  final RevealWindow _reveal = RevealWindow();

  static const int _columns = 3;
  static const double _tileHeight = AppSpacing.space96;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenMargin,
        vertical: AppSpacing.space8,
      ),
      sliver: ref
          .watch(chaptersProvider)
          .when(
            skipLoadingOnRefresh: true,
            loading: () => SliverToBoxAdapter(
              child: LoadingSkeleton.list(count: 4, height: _tileHeight),
            ),
            error: (error, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: ErrorState(
                error: error,
                onRetry: () => ref.invalidate(chaptersProvider),
              ),
            ),
            data: (surahs) {
              _reveal.closeAfterFrame();
              final byId = {for (final surah in surahs) surah.id: surah};
              return SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _columns,
                  mainAxisSpacing: AppSpacing.space12,
                  crossAxisSpacing: AppSpacing.space12,
                  mainAxisExtent: _tileHeight,
                ),
                itemCount: juzCount,
                itemBuilder: (context, index) => EntranceReveal(
                  index: index,
                  enabled: _reveal.isOpen,
                  child: _JuzTile(
                    number: index + 1,
                    surah: byId[juzStartSurah[index]],
                  ),
                ),
              );
            },
          ),
    );
  }
}

class _JuzTile extends StatelessWidget {
  const _JuzTile({required this.number, required this.surah});

  final int number;
  final Surah? surah;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final start = surah;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      button: true,
      label: start == null
          ? l10n.juzNumber(number)
          : '${l10n.juzNumber(number)}, ${start.nameSimple}',
      excludeSemantics: true,
      child: Material(
        color: palette.glassFill,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: palette.glassBorder),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: start == null ? null : () => openSurah(context, start),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$number',
                  style: AppTypography.titleLarge.copyWith(
                    color: palette.accentPositive,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  start?.nameSimple ?? l10n.juzNumber(number),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
