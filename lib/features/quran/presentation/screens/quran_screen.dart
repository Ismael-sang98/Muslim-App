import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/segmented_choice.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/quran_search_notifier.dart';
import '../../domain/reading_rules.dart';
import '../../quran_audio_screen.dart';
import '../widgets/juz_grid.dart';
import '../widgets/quran_search_field.dart';
import '../widgets/quran_search_results.dart';
import '../widgets/resume_reading_card.dart';
import '../widgets/surah_list.dart';
import 'favorites_screen.dart';

enum _QuranView { surahs, juz }

/// Quran tab (docs/05 §3 QuranHome): search, « continue reading », then the
/// surah list or the juz grid; typing ≥ 2 characters switches to results.
class QuranScreen extends ConsumerStatefulWidget {
  const QuranScreen({super.key});

  @override
  ConsumerState<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends ConsumerState<QuranScreen> {
  final TextEditingController _search = TextEditingController();
  _QuranView _view = _QuranView.surahs;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    ref.read(quranSearchQueryProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(quranSearchQueryProvider);
    final searching = isQuranSearchActive(query);
    return AppScaffold(
      inShell: true,
      body: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          final palette = AppPalette.of(context);
          return Column(
            children: [
              AppTopBar.tab(
                title: l10n.quran,
                actions: [
                  IconButton(
                    tooltip: l10n.quranAudio,
                    icon: Icon(
                      Icons.headphones_rounded,
                      color: palette.textPrimary,
                    ),
                    onPressed: () => _push(context, const QuranAudioScreen()),
                  ),
                  IconButton(
                    tooltip: l10n.favorites,
                    icon: Icon(
                      Icons.bookmarks_rounded,
                      color: palette.textPrimary,
                    ),
                    onPressed: () => _push(context, const FavoritesScreen()),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  AppSpacing.space4,
                  AppSpacing.screenMargin,
                  AppSpacing.space12,
                ),
                child: QuranSearchField(
                  controller: _search,
                  onChanged: ref.read(quranSearchQueryProvider.notifier).update,
                  onClear: _clearSearch,
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.standard),
                  switchInCurve: AppMotion.curve,
                  switchOutCurve: AppMotion.exitCurve,
                  child: searching
                      ? QuranSearchResults(
                          key: const ValueKey('search'),
                          query: query,
                        )
                      : _Browse(
                          key: const ValueKey('browse'),
                          view: _view,
                          onView: (view) => setState(() => _view = view),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _push(BuildContext context, Widget screen) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => screen));
}

class _Browse extends StatelessWidget {
  const _Browse({super.key, required this.view, required this.onView});

  final _QuranView view;
  final ValueChanged<_QuranView> onView;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
          sliver: SliverToBoxAdapter(child: ResumeReadingCard()),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenMargin,
            AppSpacing.space16,
            AppSpacing.screenMargin,
            AppSpacing.space8,
          ),
          sliver: SliverToBoxAdapter(
            child: SegmentedChoice<_QuranView>(
              options: [
                ChoiceOption(
                  _QuranView.surahs,
                  l10n.surahs,
                  icon: Icons.format_list_numbered_rounded,
                ),
                ChoiceOption(
                  _QuranView.juz,
                  l10n.juz,
                  icon: Icons.grid_view_rounded,
                ),
              ],
              selected: view,
              onSelected: onView,
            ),
          ),
        ),
        if (view == _QuranView.surahs)
          const SurahListSliver(key: ValueKey('surahs'))
        else
          const JuzGridSliver(key: ValueKey('juz')),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.space24)),
      ],
    );
  }
}
