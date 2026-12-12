import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/full_surah_audio_notifier.dart';
import '../../application/quran_audio_providers.dart';
import 'audio_play_disc.dart';
import 'audio_seek_bar.dart';
import 'player_surface.dart';
import 'playing_equalizer.dart';

/// Player of the full-surah mode (docs/05 §3 QuranAudio) on the players'
/// frosted deep-green surface: Arabic-name artwork, surah and reciter with
/// a live equalizer (tap: back to the row), close; slim seek track with
/// elapsed / total time; previous · play-pause · next.
class FullSurahPlayerBar extends ConsumerWidget {
  const FullSurahPlayerBar({super.key, required this.onShowSurah});

  final VoidCallback onShowSurah;

  static const Color _foreground = AppColors.white;
  static const double _mutedAlpha = 0.72;
  static const double _discSize = AppSpacing.controlHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final audio = ref.watch(fullSurahAudioProvider);
    final notifier = ref.read(fullSurahAudioProvider.notifier);
    final position = ref.watch(audioPositionProvider).valueOrNull;
    final duration = ref.watch(audioDurationProvider).valueOrNull;
    final muted = _foreground.withValues(alpha: _mutedAlpha);

    return PlayerSurface(
      child: SafeArea(
        top: false,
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
                  Expanded(
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: onShowSurah,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Row(
                          children: [
                            PlayerArtwork(
                              arabicName: audio.arabicName,
                              number: audio.chapterId,
                            ),
                            const SizedBox(width: AppSpacing.space12),
                            Expanded(
                              child: _Titles(
                                title: audio.surahName,
                                subtitle: audio.reciterName,
                                playing: audio.isPlaying,
                                muted: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
              showTimes: true,
              onSeek: (target) => unawaited(notifier.seek(target)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                0,
                AppSpacing.space4,
                0,
                AppSpacing.space12,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: l10n.previous,
                    iconSize: AppIconSize.lg,
                    onPressed: () => unawaited(notifier.playPrevious()),
                    icon: const Icon(
                      Icons.skip_previous_rounded,
                      color: _foreground,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space32),
                  AudioPlayDisc(
                    size: _discSize,
                    isPlaying: audio.isPlaying,
                    isLoading: audio.isLoading,
                    iconColor: AppColors.brandGreenDeep,
                    tooltip: audio.isPlaying
                        ? l10n.pauseAudio
                        : l10n.resumeAudio,
                    onPressed: () => unawaited(notifier.togglePause()),
                  ),
                  const SizedBox(width: AppSpacing.space32),
                  IconButton(
                    tooltip: l10n.next,
                    iconSize: AppIconSize.lg,
                    onPressed: () => unawaited(notifier.playNext()),
                    icon: const Icon(
                      Icons.skip_next_rounded,
                      color: _foreground,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Surah name over the reciter, the equalizer leading the reciter line.
class _Titles extends StatelessWidget {
  const _Titles({
    required this.title,
    required this.subtitle,
    required this.playing,
    required this.muted,
  });

  final String title;
  final String subtitle;
  final bool playing;
  final Color muted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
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
          PlayingEqualizer(playing: playing, color: AppColors.brandGreenLight),
          const SizedBox(width: AppSpacing.space6),
          Flexible(
            child: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption.copyWith(color: muted),
            ),
          ),
        ],
      ),
    ],
  );
}
