import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../application/quran_providers.dart';
import 'entrance_reveal.dart';
import 'surah_tile.dart';

/// The 114 surahs as a sliver: skeleton while loading, [ErrorState] with
/// retry on failure. The first visible rows rise in when it appears.
class SurahListSliver extends ConsumerStatefulWidget {
  const SurahListSliver({super.key});

  @override
  ConsumerState<SurahListSliver> createState() => _SurahListSliverState();
}

class _SurahListSliverState extends ConsumerState<SurahListSliver> {
  final RevealWindow _reveal = RevealWindow();

  static const int _skeletonRows = 8;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ref
        .watch(chaptersProvider)
        .when(
          skipLoadingOnRefresh: true,
          loading: () => SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.screenMargin),
            sliver: SliverToBoxAdapter(
              child: LoadingSkeleton.list(
                count: _skeletonRows,
                height: AppSpacing.controlHeight,
              ),
            ),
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
            return SliverList.separated(
              itemCount: surahs.length,
              itemBuilder: (context, index) => EntranceReveal(
                index: index,
                enabled: _reveal.isOpen,
                child: SurahTile(surah: surahs[index]),
              ),
              separatorBuilder: (_, _) => Divider(
                height: 1,
                indent:
                    AppSpacing.screenMargin +
                    AppSpacing.space40 +
                    AppSpacing.space16,
                endIndent: AppSpacing.screenMargin,
                color: palette.divider,
              ),
            );
          },
        );
  }
}
