import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../verse_audio_provider.dart';

/// Floating player of the verse recitation (docs/05 §3 SurahReader), on
/// the navigation bar's deep green in both themes: surah and verse, open
/// the verse, stop, position slider, previous / play-pause / next.
class VerseAudioBar extends ConsumerStatefulWidget {
  const VerseAudioBar({super.key, required this.onOpenVerse});

  final VoidCallback onOpenVerse;

  @override
  ConsumerState<VerseAudioBar> createState() => _VerseAudioBarState();
}

class _VerseAudioBarState extends ConsumerState<VerseAudioBar> {
  double? _dragMilliseconds;

  static const Color _foreground = AppColors.white;
  static const Color _accent = AppColors.brandGreenLight;
  static const double _mutedAlpha = 0.7;
  static const double _trackAlpha = 0.24;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final audio = ref.watch(audioProvider);
    final notifier = ref.read(audioProvider.notifier);
    final position = ref.watch(audioPositionProvider).valueOrNull;
    final duration = ref.watch(audioDurationProvider).valueOrNull;
    final total = (duration?.inMilliseconds ?? 0).toDouble();
    final max = total > 0 ? total : 1.0;
    final current =
        (_dragMilliseconds ?? (position?.inMilliseconds ?? 0).toDouble()).clamp(
          0.0,
          max,
        );
    final verse =
        int.tryParse(audio.currentVerseKey?.split(':').last ?? '') ?? 0;
    final muted = _foreground.withValues(alpha: _mutedAlpha);

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.space8,
        0,
        AppSpacing.space8,
        AppSpacing.space8,
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space16,
        AppSpacing.space8,
        AppSpacing.space8,
        AppSpacing.space4,
      ),
      decoration: BoxDecoration(
        color: palette.navBarBg,
        borderRadius: BorderRadius.circular(AppRadius.xxl),
        boxShadow: palette.shadowCard,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      audio.surahName.isEmpty ? l10n.quran : audio.surahName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: _foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l10n.audioVerse(verse),
                      style: AppTypography.bodySmall.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.openCurrentVerse,
                onPressed: widget.onOpenVerse,
                icon: const Icon(Icons.auto_stories_rounded, color: _accent),
              ),
              IconButton(
                tooltip: l10n.stopAudio,
                onPressed: () => unawaited(notifier.stop()),
                icon: Icon(Icons.stop_rounded, color: muted),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: AppSpacing.space4,
              activeTrackColor: _accent,
              inactiveTrackColor: _foreground.withValues(alpha: _trackAlpha),
              thumbColor: _foreground,
              overlayColor: _accent.withValues(alpha: _trackAlpha),
            ),
            child: Slider(
              max: max,
              value: current,
              onChanged: total <= 0
                  ? null
                  : (value) => setState(() => _dragMilliseconds = value),
              onChangeEnd: total <= 0
                  ? null
                  : (value) {
                      setState(() => _dragMilliseconds = null);
                      unawaited(
                        notifier.seek(Duration(milliseconds: value.round())),
                      );
                    },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: l10n.previous,
                onPressed: () => unawaited(notifier.playPrevious()),
                icon: const Icon(
                  Icons.skip_previous_rounded,
                  color: _foreground,
                ),
              ),
              const SizedBox(width: AppSpacing.space12),
              IconButton.filled(
                tooltip: audio.isPlaying ? l10n.pauseAudio : l10n.resumeAudio,
                onPressed: () => unawaited(notifier.togglePause()),
                style: IconButton.styleFrom(
                  backgroundColor: _foreground,
                  minimumSize: const Size.square(AppSpacing.minTouchTarget),
                ),
                icon: audio.isLoading
                    ? SizedBox.square(
                        dimension: AppIconSize.sm,
                        child: CircularProgressIndicator(
                          strokeWidth: AppSpacing.space2,
                          color: palette.navBarBg,
                        ),
                      )
                    : Icon(
                        audio.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: palette.navBarBg,
                      ),
              ),
              const SizedBox(width: AppSpacing.space12),
              IconButton(
                tooltip: l10n.next,
                onPressed: () => unawaited(notifier.playNext()),
                icon: const Icon(Icons.skip_next_rounded, color: _foreground),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
