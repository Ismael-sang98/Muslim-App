import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/full_surah_bookmark.dart';
import '../../domain/reading_rules.dart';

/// « Resume listening » (PRD M10.2): surah, reciter and the position saved
/// in the bookmark, with the share already heard. Mirrors the reading card.
class ResumeListeningCard extends StatelessWidget {
  const ResumeListeningCard({
    super.key,
    required this.bookmark,
    required this.isLoading,
    required this.onTap,
  });

  final FullSurahResumeBookmark bookmark;
  final bool isLoading;
  final VoidCallback onTap;

  static const double _iconTileAlpha = 0.14;
  static const double _trackAlpha = 0.14;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final surah = '${bookmark.chapterId}. ${bookmark.surahName}';
    final detail = [
      surah,
      if (bookmark.reciterName.isNotEmpty) bookmark.reciterName,
    ].join('  ·  ');
    final time = bookmark.durationMilliseconds > 0
        ? '${formatPlaybackTime(bookmark.position)}'
              ' / ${formatPlaybackTime(bookmark.duration)}'
        : formatPlaybackTime(bookmark.position);
    final tabular = AppTypography.caption.copyWith(
      color: palette.textMuted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return PressableScale(
      child: Semantics(
        button: true,
        label: '${l10n.resumeListening}, $detail, $time',
        excludeSemantics: true,
        child: GlassCard(
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              onTap: isLoading ? null : onTap,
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
                              Icons.headphones_rounded,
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
                                l10n.resumeListening,
                                style: AppTypography.titleSmall.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                detail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space8),
                        _Glyph(isLoading: isLoading),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.space12),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: bookmark.progress),
                              duration: AppMotion.of(
                                context,
                                AppMotion.entrance,
                              ),
                              curve: AppMotion.curve,
                              builder: (context, fill, _) =>
                                  LinearProgressIndicator(
                                    value: fill,
                                    minHeight: AppSpacing.space4,
                                    color: palette.accentPositive,
                                    backgroundColor: palette.accentPositive
                                        .withValues(alpha: _trackAlpha),
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space12),
                        Text(time, style: tabular),
                      ],
                    ),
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

/// Play glyph, replaced by a spinner while the saved track loads.
class _Glyph extends StatelessWidget {
  const _Glyph({required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SizedBox.square(
      dimension: AppIconSize.disc,
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.fast),
        transitionBuilder: (child, animation) =>
            AppMotion.fadeScaleTransition(animation: animation, child: child),
        child: isLoading
            ? Padding(
                key: const ValueKey('loading'),
                padding: const EdgeInsets.all(AppSpacing.space8),
                child: CircularProgressIndicator(
                  strokeWidth: AppSpacing.space2,
                  color: palette.accentPositive,
                ),
              )
            : DecoratedBox(
                key: const ValueKey('play'),
                decoration: BoxDecoration(
                  color: palette.accentPositive,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: palette.buttonFilledFg,
                ),
              ),
      ),
    );
  }
}
