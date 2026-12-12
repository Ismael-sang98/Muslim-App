import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/full_surah_audio_notifier.dart';
import '../../application/quran_audio_providers.dart';
import 'audio_play_disc.dart';
import 'audio_seek_bar.dart';

/// Player of the full-surah mode (docs/05 §3 QuranAudio), on the
/// navigation bar's deep green in both themes, like the reader's player:
/// surah and reciter (tap: back to the row), seek track with elapsed /
/// total time, then previous · play-pause · next.
class FullSurahPlayerBar extends ConsumerWidget {
  const FullSurahPlayerBar({super.key, required this.onShowSurah});

  final VoidCallback onShowSurah;

  static const Color _foreground = AppColors.white;
  static const double _mutedAlpha = 0.72;
  static const double _discSize = AppSpacing.controlHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final audio = ref.watch(fullSurahAudioProvider);
    final notifier = ref.read(fullSurahAudioProvider.notifier);
    final position = ref.watch(audioPositionProvider).valueOrNull;
    final duration = ref.watch(audioDurationProvider).valueOrNull;
    final muted = _foreground.withValues(alpha: _mutedAlpha);

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.space12,
        0,
        AppSpacing.space12,
        AppSpacing.space12,
      ),
      decoration: BoxDecoration(
        color: palette.navBarBg,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: palette.shadowCard,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space16,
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
                                '${audio.chapterId ?? ''}. ${audio.surahName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleSmall.copyWith(
                                  color: _foreground,
                                ),
                              ),
                              if (audio.reciterName.isNotEmpty)
                                Text(
                                  audio.reciterName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.caption.copyWith(
                                    color: muted,
                                  ),
                                ),
                            ],
                          ),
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
              padding: const EdgeInsets.only(bottom: AppSpacing.space8),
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
                  const SizedBox(width: AppSpacing.space24),
                  AudioPlayDisc(
                    size: _discSize,
                    isPlaying: audio.isPlaying,
                    isLoading: audio.isLoading,
                    iconColor: palette.navBarBg,
                    tooltip: audio.isPlaying
                        ? l10n.pauseAudio
                        : l10n.resumeAudio,
                    onPressed: () => unawaited(notifier.togglePause()),
                  ),
                  const SizedBox(width: AppSpacing.space24),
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
