import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/quran_providers.dart';
import '../../application/quran_search_notifier.dart';
import '../../domain/reading_rules.dart';
import '../../domain/surah.dart';
import '../../domain/verse.dart';
import '../quran_navigation.dart';
import 'surah_tile.dart';

/// Search mode (PRD M9.3): « go to verse » for `S:V`, matching surahs, then
/// verses from the API (or the cached surahs offline).
class QuranSearchResults extends ConsumerWidget {
  const QuranSearchResults({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final surahs = ref.watch(chaptersProvider).valueOrNull ?? const <Surah>[];
    final reference = parseVerseReference(query);
    Surah? target;
    for (final surah in surahs) {
      if (surah.id == reference?.surahId) target = surah;
    }
    final matches = reference == null
        ? filterSurahs(surahs, query)
        : const <Surah>[];
    final verses = ref.watch(quranVerseSearchProvider(query));
    final found = verses.valueOrNull ?? const <Verse>[];

    if (target == null &&
        matches.isEmpty &&
        !verses.isLoading &&
        found.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: l10n.noResultsFor(query.trim()),
      );
    }
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: AppSpacing.space24),
      children: [
        if (target != null && reference != null)
          _GoToVerseTile(
            surah: target,
            verseNumber: target.clampVerse(reference.verseNumber),
          ),
        if (matches.isNotEmpty) ...[
          _Header(label: l10n.surahs, icon: Icons.menu_book_rounded),
          for (final surah in matches) SurahTile(surah: surah),
        ],
        if (reference == null) ...[
          _Header(label: l10n.verses, icon: Icons.format_quote_rounded),
          if (verses.isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.space24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (found.isEmpty)
            _Note(text: l10n.noVerseResults)
          else
            for (final verse in found) _VerseResultTile(verse: verse),
        ],
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenMargin,
      AppSpacing.space16,
      AppSpacing.screenMargin,
      AppSpacing.space4,
    ),
    child: SectionHeader(label: label, icon: icon),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.screenMargin,
      vertical: AppSpacing.space12,
    ),
    child: Text(
      text,
      style: AppTypography.body.copyWith(
        color: AppPalette.of(context).textSecondary,
      ),
    ),
  );
}

class _GoToVerseTile extends StatelessWidget {
  const _GoToVerseTile({required this.surah, required this.verseNumber});

  final Surah surah;
  final int verseNumber;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenMargin,
      ),
      leading: Icon(Icons.near_me_rounded, color: palette.accentPositive),
      title: Text(
        l10n.goDirectly,
        style: AppTypography.titleSmall.copyWith(color: palette.textPrimary),
      ),
      subtitle: Text(
        l10n.verseLabel(surah.nameSimple, verseNumber),
        style: AppTypography.bodySmall.copyWith(color: palette.textSecondary),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: palette.textMuted),
      onTap: () => openSurah(context, surah, verseNumber: verseNumber),
    );
  }
}

class _VerseResultTile extends ConsumerWidget {
  const _VerseResultTile({required this.verse});

  final Verse verse;

  static const int _lines = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final text = verse.translationIn(ref.watch(selectedQuranLanguageProvider));
    return InkWell(
      onTap: () => openSurahById(
        context,
        ref,
        verse.surahId,
        verseNumber: verse.verseNumber,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenMargin,
          vertical: AppSpacing.space12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              verse.verseKey,
              style: AppTypography.label.copyWith(
                color: palette.accentPositive,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: AppSpacing.space4),
            Text(
              text,
              maxLines: _lines,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body.copyWith(color: palette.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
