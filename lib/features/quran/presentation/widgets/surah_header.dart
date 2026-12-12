import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/surah.dart';
import 'surah_number_badge.dart';

/// Opening of a surah in the reader: the number diamond (landing point of
/// the list's hero), the Arabic name, its meaning and facts, then the
/// Bismillah — except before surah 9 (PRD M9.4).
class SurahHeader extends StatelessWidget {
  const SurahHeader({super.key, required this.surah, required this.fontSize});

  final Surah surah;

  /// Reader's Arabic size, so the Bismillah follows « Aa ».
  final double fontSize;

  static const String bismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';
  static const double _badgeSize = AppSpacing.space40 + AppSpacing.space16;
  static const double _nameScale = 2;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final place = switch (surah.revelationPlace) {
      RevelationPlace.makkah => l10n.revelationMakkah,
      RevelationPlace.madinah => l10n.revelationMadinah,
      RevelationPlace.unknown => null,
    };
    final meaning = surah.meaningIn(
      Localizations.localeOf(context).languageCode,
    );
    final facts = [?place, l10n.versesCount(surah.versesCount)].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.space8,
        AppSpacing.screenMargin,
        AppSpacing.space16,
      ),
      child: Column(
        children: [
          SurahNumberBadge(
            number: surah.id,
            size: _badgeSize,
            heroTag: SurahNumberBadge.surahTag(surah.id),
          ),
          const SizedBox(height: AppSpacing.space8),
          Text(
            surah.nameArabic,
            textDirection: TextDirection.rtl,
            style: AppTypography.arabicTitle.copyWith(
              color: palette.textPrimary,
              fontSize: AppTypography.arabicTitle.fontSize! * _nameScale,
            ),
          ),
          if (meaning.isNotEmpty)
            Text(
              meaning,
              textAlign: TextAlign.center,
              style: AppTypography.titleSmall.copyWith(
                color: palette.textSecondary,
              ),
            ),
          const SizedBox(height: AppSpacing.space4),
          Text(
            facts,
            style: AppTypography.caption.copyWith(color: palette.textMuted),
          ),
          if (surah.hasBismillahHeader) ...[
            const SizedBox(height: AppSpacing.space24),
            _Bismillah(fontSize: fontSize),
          ],
        ],
      ),
    );
  }
}

class _Bismillah extends StatelessWidget {
  const _Bismillah({required this.fontSize});

  final double fontSize;

  static const double _ruleAlpha = 0.4;
  static const double _textShare = 0.8;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final rule = Expanded(
      child: Divider(
        color: palette.accentPositive.withValues(alpha: _ruleAlpha),
      ),
    );
    // The text keeps its natural width (wrapping past [_textShare] of the
    // row) and both rules share what is left, so it sits dead centre.
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          rule,
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth * _textShare,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space12,
              ),
              child: Text(
                SurahHeader.bismillah,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                style: AppTypography.arabicVerse(
                  size: fontSize,
                ).copyWith(color: palette.accentPositive),
              ),
            ),
          ),
          rule,
        ],
      ),
    );
  }
}
