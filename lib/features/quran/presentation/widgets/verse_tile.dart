import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../application/favorites_notifier.dart';
import '../../domain/surah.dart';
import '../../domain/verse.dart';
import '../../application/verse_audio_notifier.dart';
import 'surah_number_badge.dart';
import 'verse_actions_sheet.dart';
import 'verse_play_button.dart';

/// One verse of the reader (docs/05 §3 SurahReader): number, play, Arabic
/// on the right, translation below. The verse being recited is tinted and
/// outlined; a long press opens its actions.
class VerseTile extends ConsumerWidget {
  const VerseTile({
    super.key,
    required this.verse,
    required this.surah,
    required this.translation,
    required this.arabicSize,
    required this.translationSize,
    required this.verseOrder,
  });

  final Verse verse;
  final Surah surah;
  final String translation;
  final double arabicSize;
  final double translationSize;
  final List<String> verseOrder;

  static const double _badgeSize = AppSpacing.space32;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final isFavorite = ref.watch(
      favoritesProvider.select(
        (favorites) => favorites.any((f) => f.verseKey == verse.verseKey),
      ),
    );
    final isActive = ref.watch(
      verseAudioProvider.select(
        (audio) => audio.currentVerseKey == verse.verseKey,
      ),
    );
    final radius = BorderRadius.circular(AppRadius.lg);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space8,
        vertical: AppSpacing.space2,
      ),
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.standard),
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          color: isActive
              ? palette.glassFill
              : palette.glassFill.withValues(alpha: 0),
          borderRadius: radius,
          border: Border.all(
            color: isActive
                ? palette.accentPositive
                : palette.accentPositive.withValues(alpha: 0),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onLongPress: () =>
                showVerseActions(context, verse: verse, surah: surah),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space8,
                AppSpacing.space8,
                AppSpacing.space8,
                AppSpacing.space16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SurahNumberBadge(
                        number: verse.verseNumber,
                        size: _badgeSize,
                      ),
                      if (isFavorite) ...[
                        const SizedBox(width: AppSpacing.space8),
                        Icon(
                          Icons.bookmark_rounded,
                          size: AppIconSize.sm,
                          color: palette.accentPositive,
                        ),
                      ],
                      const Spacer(),
                      VersePlayButton(
                        verseKey: verse.verseKey,
                        verseNumber: verse.verseNumber,
                        surahId: surah.id,
                        surahName: surah.nameSimple,
                        verseOrder: verseOrder,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.space8),
                  Text(
                    verse.arabic,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: AppTypography.arabicVerse(
                      size: arabicSize,
                    ).copyWith(color: palette.textPrimary),
                  ),
                  if (translation.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.space8),
                    Text(
                      translation,
                      style: AppTypography.bodyLarge.copyWith(
                        fontSize: translationSize,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
