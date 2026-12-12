import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../quran/application/daily_verse_provider.dart';
import '../../../quran/application/quran_providers.dart';
import '../../../quran/presentation/quran_navigation.dart';

/// Verse of the day (docs/01 §5.11): Arabic on 4 lines, translation on 3;
/// a tap opens the surah at that verse. Hidden while loading or on error.
/// Its data and navigation still come from the Quran module (slice 7).
class DailyVerseCard extends ConsumerWidget {
  const DailyVerseCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verse = ref.watch(dailyVerseProvider).valueOrNull;
    if (verse == null) return const SizedBox.shrink();
    final translation = verse.translationIn(
      ref.watch(selectedQuranLanguageProvider),
    );

    return PressableScale(
      child: Semantics(
        button: true,
        child: GlassCard(
          blur: GlassCard.blurSubtle,
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              onTap: () => openSurahById(
                context,
                ref,
                verse.surahId,
                verseNumber: verse.verseNumber,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: _VerseBody(
                  verseKey: verse.verseKey,
                  arabic: verse.arabic,
                  translation: translation,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerseBody extends StatelessWidget {
  const _VerseBody({
    required this.verseKey,
    required this.arabic,
    required this.translation,
  });

  static const int _arabicLines = 4;
  static const int _translationLines = 3;

  final String verseKey;
  final String arabic;
  final String translation;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _VerseHeader(verseKey: verseKey),
        const SizedBox(height: AppSpacing.space8),
        Text(
          arabic,
          textAlign: TextAlign.right,
          textDirection: TextDirection.rtl,
          maxLines: _arabicLines,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.arabicCard.copyWith(color: palette.textPrimary),
        ),
        if (translation.isNotEmpty) ...[
          Divider(height: AppSpacing.space16, color: palette.divider),
          Text(
            translation,
            maxLines: _translationLines,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _VerseHeader extends StatelessWidget {
  const _VerseHeader({required this.verseKey});

  final String verseKey;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Row(
      children: [
        Icon(
          Icons.menu_book_rounded,
          size: AppIconSize.xs,
          color: palette.accentPositive,
        ),
        const SizedBox(width: AppSpacing.space8),
        Expanded(
          child: Text(
            AppLocalizations.of(context).verseOfTheDay,
            style: AppTypography.label.copyWith(color: palette.accentPositive),
          ),
        ),
        if (verseKey.isNotEmpty)
          Text(
            verseKey,
            style: AppTypography.label.copyWith(color: palette.accentPositive),
          ),
      ],
    );
  }
}
