import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../domain/hadith.dart';
import 'hadith_card.dart';

/// One page of the reader: number, grade, chapter and the whole text,
/// selectable and left-aligned (ADR 0004), slightly larger than in lists.
class HadithPageView extends ConsumerWidget {
  const HadithPageView({super.key, required this.page, this.sectionName});

  final HadithPage page;
  final String? sectionName;

  /// Reading size over the list size, and its line height.
  static const double _readingBoost = 2;
  static const double _lineHeight = 1.65;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final fontSize = ref.watch(hadithFontSizeProvider) + _readingBoost;
    final hadith = page.hadith;
    final section = sectionName;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.space8,
        AppSpacing.screenMargin,
        AppSpacing.space24,
      ),
      child: GlassCard(
        blur: GlassCard.blurSubtle,
        padding: const EdgeInsets.all(AppSpacing.space20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    l10n.hadithNumber(hadith.number),
                    style: AppTypography.titleSmall.copyWith(
                      color: palette.accentPositive,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (hadith.grade.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.space8),
                  Flexible(child: HadithGrade(grade: hadith.grade)),
                ],
              ],
            ),
            if (section != null) ...[
              const SizedBox(height: AppSpacing.space4),
              Text(
                section,
                style: AppTypography.caption.copyWith(color: palette.textMuted),
              ),
            ],
            const SizedBox(height: AppSpacing.space16),
            SelectableText(
              hadith.text,
              style: AppTypography.bodyLarge.copyWith(
                fontSize: fontSize,
                height: _lineHeight,
                color: palette.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
