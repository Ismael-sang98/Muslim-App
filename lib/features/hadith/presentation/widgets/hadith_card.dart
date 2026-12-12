import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../domain/hadith.dart';
import 'hadith_actions_sheet.dart';

/// A hadith in a list (docs/05 §3 HadithHome): number, grade, an excerpt
/// left-aligned (ADR 0004) and a favourite star. Tap opens the reader,
/// long press or « ⋯ » the actions.
class HadithCard extends ConsumerWidget {
  const HadithCard({
    super.key,
    required this.page,
    required this.onOpen,
    this.caption,
  });

  final HadithPage page;
  final VoidCallback onOpen;

  /// Line above the text: the chapter while searching, the collection
  /// among favourites.
  final String? caption;

  static const int _excerptLines = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final fontSize = ref.watch(hadithFontSizeProvider);
    final hadith = page.hadith;
    final section = caption;
    final radius = BorderRadius.circular(AppRadius.xl);
    return GlassCard(
      blur: GlassCard.blurSubtle,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onOpen,
          onLongPress: () => unawaited(showHadithActions(context, page)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.cardPadding,
              AppSpacing.space4,
              AppSpacing.space4,
              AppSpacing.cardPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Text(
                            l10n.hadithNumber(hadith.number),
                            style: AppTypography.label.copyWith(
                              color: palette.accentPositive,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (hadith.grade.isNotEmpty) ...[
                            const SizedBox(width: AppSpacing.space8),
                            Flexible(child: HadithGrade(grade: hadith.grade)),
                          ],
                        ],
                      ),
                    ),
                    _FavoriteStar(page: page),
                    IconButton(
                      tooltip: l10n.moreActions,
                      onPressed: () =>
                          unawaited(showHadithActions(context, page)),
                      icon: Icon(
                        Icons.more_horiz_rounded,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
                if (section != null) ...[
                  Text(
                    section,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space4),
                ],
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.space12),
                  child: Text(
                    hadith.text,
                    maxLines: _excerptLines,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      fontSize: fontSize,
                      color: palette.textPrimary,
                    ),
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

/// Authenticity grade, e.g. « Sahih », as a quiet outlined pill.
class HadithGrade extends StatelessWidget {
  const HadithGrade({super.key, required this.grade});

  final String grade;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: palette.glassBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space8,
          vertical: AppSpacing.space2,
        ),
        child: Text(
          grade,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.caption.copyWith(color: palette.textSecondary),
        ),
      ),
    );
  }
}

class _FavoriteStar extends ConsumerWidget {
  const _FavoriteStar({required this.page});

  final HadithPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final isFavorite = watchIsFavorite(ref, page);
    return IconButton(
      tooltip: isFavorite ? l10n.removeFromFavorites : l10n.addToFavorites,
      onPressed: () => toggleFavorite(ref, page),
      icon: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.fast),
        transitionBuilder: (child, animation) =>
            AppMotion.fadeScaleTransition(animation: animation, child: child),
        child: Icon(
          isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
          key: ValueKey(isFavorite),
          color: isFavorite ? palette.accentPositive : palette.textMuted,
        ),
      ),
    );
  }
}
