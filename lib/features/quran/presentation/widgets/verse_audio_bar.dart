import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/reading_rules.dart';
import '../../verse_audio_provider.dart';

/// Floating player of the verse recitation (docs/05 §3 SurahReader), on
/// the navigation bar's deep green in both themes. One compact row — play
/// disc, surah / verse / time (tap: back to the verse), previous, next,
/// close — over a slim seek track.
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
  static const double _mutedAlpha = 0.72;
  static const double _trackAlpha = 0.2;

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
    final time = total > 0
        ? '${formatPlaybackTime(Duration(milliseconds: current.round()))}'
              ' / ${formatPlaybackTime(Duration(milliseconds: total.round()))}'
        : null;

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
                _PlayDisc(
                  isPlaying: audio.isPlaying,
                  isLoading: audio.isLoading,
                  iconColor: palette.navBarBg,
                  tooltip: audio.isPlaying ? l10n.pauseAudio : l10n.resumeAudio,
                  onPressed: () => unawaited(notifier.togglePause()),
                ),
                const SizedBox(width: AppSpacing.space12),
                Expanded(
                  child: _NowPlaying(
                    title: audio.surahName.isEmpty
                        ? l10n.quran
                        : audio.surahName,
                    detail: [l10n.audioVerse(verse), ?time].join('  ·  '),
                    detailColor: muted,
                    semanticHint: l10n.openCurrentVerse,
                    onTap: widget.onOpenVerse,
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
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: AppSpacing.space4,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space24,
                AppSpacing.space12,
                AppSpacing.space24,
                AppSpacing.space16,
              ),
              activeTrackColor: _accent,
              inactiveTrackColor: _foreground.withValues(alpha: _trackAlpha),
              thumbColor: _accent,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: AppSpacing.space6,
              ),
              overlayColor: _accent.withValues(alpha: _trackAlpha),
              overlayShape: const RoundSliderOverlayShape(
                overlayRadius: AppSpacing.space16,
              ),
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
        ],
      ),
    );
  }
}

/// Accent disc; the play / pause / loading glyphs cross-fade.
class _PlayDisc extends StatelessWidget {
  const _PlayDisc({
    required this.isPlaying,
    required this.isLoading,
    required this.iconColor,
    required this.tooltip,
    required this.onPressed,
  });

  final bool isPlaying;
  final bool isLoading;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final Widget glyph = isLoading
        ? SizedBox.square(
            key: const ValueKey('loading'),
            dimension: AppIconSize.sm,
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.space2,
              color: iconColor,
            ),
          )
        : Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey(isPlaying),
            color: iconColor,
          );
    return IconButton.filled(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.brandGreenLight,
        minimumSize: const Size.square(AppSpacing.minTouchTarget),
      ),
      icon: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.fast),
        transitionBuilder: (child, animation) =>
            AppMotion.fadeScaleTransition(animation: animation, child: child),
        child: glyph,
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
    required this.semanticHint,
    required this.onTap,
  });

  final String title;
  final String detail;
  final Color detailColor;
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
                ),
              ),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: detailColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
