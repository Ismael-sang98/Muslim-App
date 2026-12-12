import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/app_exception.dart';
import '../../../../core/api/error_messages.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fallback_badge.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../quran/presentation/widgets/entrance_reveal.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../application/hadith_edition_notifier.dart';
import '../../domain/hadith.dart';
import '../../domain/hadith_rules.dart';
import '../hadith_navigation.dart';
import 'hadith_card.dart';
import 'hadith_sheets.dart';
import 'resume_hadith_banner.dart';

/// The hadiths of one edition (docs/05 §3 HadithHome): fallback badge,
/// resume banner, count and chapters, then the list — grouped under chapter
/// headers while browsing, filtered while searching. Pull to refresh.
class HadithList extends ConsumerStatefulWidget {
  const HadithList({super.key, required this.editionKey, required this.view});

  final HadithEditionKey editionKey;
  final HadithEditionView view;

  @override
  ConsumerState<HadithList> createState() => _HadithListState();
}

class _HadithListState extends ConsumerState<HadithList> {
  final RevealWindow _reveal = RevealWindow();

  HadithEdition get _edition => widget.view.edition;
  List<Hadith> get _all => widget.view.index.hadiths;
  String get _collection => widget.editionKey.collection;

  void _open(int index) => unawaited(
    openHadithReader(
      context,
      pages: [
        for (final hadith in _all)
          (
            edition: _edition.id,
            collectionName: _edition.collectionName,
            hadith: hadith,
          ),
      ],
      initialIndex: index,
      collection: _collection,
      sections: _edition.sections,
    ),
  );

  Future<void> _openChapters() async {
    final section = await showHadithChapters(context, _edition.sections);
    if (section == null || !mounted) return;
    final index = indexOfSection(_all, section);
    if (index != null) _open(index);
  }

  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    final error = await ref
        .read(hadithEditionProvider(widget.editionKey).notifier)
        .refresh();
    if (error == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            error is AppException
                ? errorMessage(l10n, error)
                : l10n.loadingError,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(hadithQueryProvider);
    final lastRead = ref.watch(hadithProgressProvider(_collection));
    final browsing = query.trim().isEmpty;
    final visible = widget.view.index.search(query);
    final rows = buildHadithRows(
      _all,
      visible,
      _edition.sections,
      browsing: browsing,
    );
    final resumeIndex = browsing ? indexOfNumber(_all, lastRead) : null;
    final header = <Widget>[
      if (widget.view.usedFallback) const FallbackBadge(),
      if (resumeIndex != null && lastRead != null)
        ResumeHadithBanner(number: lastRead, onTap: () => _open(resumeIndex)),
      _CountStrip(
        count: visible.length,
        onChapters: browsing && _edition.sections.isNotEmpty
            ? _openChapters
            : null,
      ),
    ];
    _reveal.closeAfterFrame();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.space8,
          AppSpacing.screenMargin,
          AppSpacing.space32,
        ),
        itemCount: header.length + (rows.isEmpty ? 1 : rows.length),
        itemBuilder: (context, index) {
          if (index < header.length) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space8),
              child: header[index],
            );
          }
          if (rows.isEmpty) {
            return EmptyState(
              icon: Icons.search_off_rounded,
              title: l10n.noResults,
            );
          }
          final rowIndex = index - header.length;
          return EntranceReveal(
            index: rowIndex,
            enabled: _reveal.isOpen,
            child: switch (rows[rowIndex]) {
              HadithSectionRow(:final section) => _SectionHeader(
                name: section.name,
              ),
              HadithItemRow(:final hadith, index: final position) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
                child: HadithCard(
                  key: ValueKey(hadith.number),
                  page: (
                    edition: _edition.id,
                    collectionName: _edition.collectionName,
                    hadith: hadith,
                  ),
                  caption: browsing
                      ? null
                      : _edition.sectionFor(hadith.number)?.name,
                  onOpen: () => _open(position),
                ),
              ),
            },
          );
        },
      ),
    );
  }
}

class _CountStrip extends StatelessWidget {
  const _CountStrip({required this.count, required this.onChapters});

  final int count;
  final VoidCallback? onChapters;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final chapters = onChapters;
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.hadithCount(count),
            style: AppTypography.caption.copyWith(color: palette.textMuted),
          ),
        ),
        if (chapters != null)
          TextButton.icon(
            onPressed: chapters,
            style: TextButton.styleFrom(
              foregroundColor: palette.accentPositive,
            ),
            icon: const Icon(Icons.toc_rounded, size: AppIconSize.sm),
            label: Text(l10n.chapters),
          ),
      ],
    );
  }
}

/// Chapter name opening its group of hadiths.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space4,
        AppSpacing.space4,
        AppSpacing.space4,
        AppSpacing.space8,
      ),
      child: Semantics(
        header: true,
        child: Text(
          name,
          style: AppTypography.label.copyWith(
            color: palette.accentPositive,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
