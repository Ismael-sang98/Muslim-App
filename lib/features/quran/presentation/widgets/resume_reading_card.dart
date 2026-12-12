import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/last_read_notifier.dart';
import '../../application/quran_providers.dart';
import '../quran_navigation.dart';

/// « Continue reading » (PRD M9.5): the surah and verse last read, with the
/// share of the surah already read. Hidden without a saved position.
class ResumeReadingCard extends ConsumerWidget {
  const ResumeReadingCard({super.key});

  static const double _barHeight = AppSpacing.space4;
  static const double _iconTileAlpha = 0.14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastRead = ref.watch(lastReadProvider);
    if (lastRead == null) return const SizedBox.shrink();
    final surah = ref.watch(surahProvider(lastRead.surahId)).valueOrNull;
    if (surah == null) return const SizedBox.shrink();
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final verse = surah.clampVerse(lastRead.verseNumber);
    final progress = verse / surah.versesCount;
    final label = l10n.verseLabel(surah.nameSimple, verse);

    return PressableScale(
      child: Semantics(
        button: true,
        label: '${l10n.continueReading}, $label',
        excludeSemantics: true,
        child: GlassCard(
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              onTap: () => openSurah(context, surah, verseNumber: verse),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.accentPositive.withValues(
                              alpha: _iconTileAlpha,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.space8),
                            child: Icon(
                              Icons.auto_stories_rounded,
                              size: AppIconSize.md,
                              color: palette.accentPositive,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.continueReading,
                                style: AppTypography.titleSmall.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          surah.nameArabic,
                          textDirection: TextDirection.rtl,
                          style: AppTypography.arabicTitle.copyWith(
                            color: palette.accentPositive,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.space12),
                    _ProgressBar(value: progress, height: _barHeight),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Share of the surah read; fills from zero when the card appears.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value, required this.height});

  final double value;
  final double height;

  static const double _trackAlpha = 0.14;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0, 1)),
        duration: AppMotion.of(context, AppMotion.entrance),
        curve: AppMotion.curve,
        builder: (context, fill, _) => LinearProgressIndicator(
          value: fill,
          minHeight: height,
          color: palette.accentPositive,
          backgroundColor: palette.accentPositive.withValues(
            alpha: _trackAlpha,
          ),
        ),
      ),
    );
  }
}
