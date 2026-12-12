import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/reading_rules.dart';
import 'audio_play_disc.dart';
import 'audio_seek_bar.dart';
import 'player_surface.dart';
import 'playing_equalizer.dart';
import '../../application/quran_audio_providers.dart';
import '../../application/verse_audio_notifier.dart';

/// Floating player of the verse recitation (docs/05 §3 SurahReader), on
/// the navigation bar's deep green in both themes. One compact row — play
/// disc, surah / verse / time (tap: back to the verse), previous, next,
/// close — over a slim seek track.
class VerseAudioBar extends ConsumerWidget {
  const VerseAudioBar({super.key, required this.onOpenVerse});

  final VoidCallback onOpenVerse;

  static const Color _foreground = AppColors.white;
  static const double _mutedAlpha = 0.72;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final audio = ref.watch(verseAudioProvider);
    final notifier = ref.read(verseAudioProvider.notifier);
    final position = ref.watch(audioPositionProvider).valueOrNull;
    final duration = ref.watch(audioDurationProvider).valueOrNull;
    final muted = _foreground.withValues(alpha: _mutedAlpha);
    final time = duration != null && duration > Duration.zero
        ? '${formatPlaybackTime(position ?? Duration.zero)}'
              ' / ${formatPlaybackTime(duration)}'
        : null;

    return PlayerSurface(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space12,
              AppSpacing.space12,
              AppSpacing.space4,
              0,
            ),
            child: Row(
              children: [
                AudioPlayDisc(
                  isPlaying: audio.isPlaying,
                  isLoading: audio.isLoading,
                  iconColor: AppColors.brandGreenDeep,
                  tooltip: audio.isPlaying ? l10n.pauseAudio : l10n.resumeAudio,
                  onPressed: () => unawaited(notifier.togglePause()),
                ),
                const SizedBox(width: AppSpacing.space12),
                Expanded(
                  child: _NowPlaying(
                    title: audio.surahName.isEmpty
                        ? l10n.quran
                        : audio.surahName,
                    detail: [
                      l10n.audioVerse(audio.verseNumber),
                      ?time,
                    ].join('  ·  '),
                    detailColor: muted,
                    playing: audio.isPlaying,
                    semanticHint: l10n.openCurrentVerse,
                    onTap: onOpenVerse,
                  ),
                ),
                IconButton(
                  tooltip: l10n.previous,
                  onPressed: () => unawaited(notifier.playPrevious()),
                  icon: const Icon(
                    Icons.skip_previous_rounded,
                    color: _foreground,
                  ),
                ),
                IconButton(
                  tooltip: l10n.next,
                  onPressed: () => unawaited(notifier.playNext()),
                  icon: const Icon(Icons.skip_next_rounded, color: _foreground),
                ),
                IconButton(
                  tooltip: l10n.stopAudio,
                  onPressed: () => unawaited(notifier.stop()),
                  icon: Icon(Icons.close_rounded, color: muted),
                ),
              ],
            ),
          ),
          AudioSeekBar(
            position: position ?? Duration.zero,
            duration: duration,
            onSeek: (target) => unawaited(notifier.seek(target)),
          ),
        ],
      ),
    );
  }
}

/// Surah and verse being recited; tapping brings that verse into view.
class _NowPlaying extends StatelessWidget {
  const _NowPlaying({
    required this.title,
    required this.detail,
    required this.detailColor,
    required this.playing,
    required this.semanticHint,
    required this.onTap,
  });

  final String title;
  final String detail;
  final Color detailColor;
  final bool playing;
  final String semanticHint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      hint: semanticHint,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.space2),
              Row(
                children: [
                  PlayingEqualizer(
                    playing: playing,
                    color: AppColors.brandGreenLight,
                  ),
                  const SizedBox(width: AppSpacing.space6),
                  Flexible(
                    child: Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: detailColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
