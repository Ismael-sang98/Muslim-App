import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/hadith.dart';
import 'hadith_actions_sheet.dart';

/// Bottom bar of the reader: previous, favourite / copy / share of the
/// page shown, next. The favourite uses the page's own edition (DEF-05).
class HadithDetailActions extends ConsumerWidget {
  const HadithDetailActions({
    super.key,
    required this.page,
    required this.onPrevious,
    required this.onNext,
  });

  final HadithPage page;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final isFavorite = watchIsFavorite(ref, page);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space8,
          0,
          AppSpacing.space8,
          AppSpacing.space8,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: l10n.previous,
              onPressed: onPrevious,
              color: palette.textPrimary,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            const Spacer(),
            IconButton(
              tooltip: isFavorite ? l10n.favorited : l10n.favorite,
              onPressed: () => toggleFavorite(ref, page),
              icon: AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotion.fast),
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: Icon(
                  isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                  key: ValueKey(isFavorite),
                  color: isFavorite
                      ? palette.accentPositive
                      : palette.textPrimary,
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.copy,
              onPressed: () => unawaited(copyHadith(context, page)),
              color: palette.textPrimary,
              icon: const Icon(Icons.content_copy_rounded),
            ),
            IconButton(
              tooltip: l10n.share,
              onPressed: () => unawaited(shareHadith(page)),
              color: palette.textPrimary,
              icon: const Icon(Icons.ios_share_rounded),
            ),
            const Spacer(),
            IconButton(
              tooltip: l10n.next,
              onPressed: onNext,
              color: palette.textPrimary,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
