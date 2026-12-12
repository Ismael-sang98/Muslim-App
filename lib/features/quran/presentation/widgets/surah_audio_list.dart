import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/audio_catalog.dart';
import '../../domain/audio_rules.dart';
import 'entrance_reveal.dart';
import 'surah_number_badge.dart';

/// Playback of one row: idle, current and loading, or current and playing.
typedef RowPlayback = ({bool current, bool loading, bool playing});

/// The reciter's surahs (docs/05 §3 QuranAudio, ADR 0004): one main action
/// per row — play — and the download state as a secondary status icon.
class SurahAudioList extends StatefulWidget {
  const SurahAudioList({
    super.key,
    required this.tracks,
    required this.downloaded,
    required this.offline,
    required this.playbackOf,
    required this.onPlay,
    required this.onDelete,
    required this.controller,
    required this.bottomPadding,
  });

  final List<FullSurahTrack> tracks;
  final Set<int> downloaded;

  /// Without network only downloaded surahs play.
  final bool offline;
  final RowPlayback Function(int chapterId) playbackOf;
  final ValueChanged<FullSurahTrack> onPlay;
  final ValueChanged<FullSurahTrack> onDelete;
  final ScrollController controller;
  final double bottomPadding;

  /// Fixed row height, so the list can open at the current surah.
  static const double itemExtent =
      AppSpacing.controlHeight + AppSpacing.space16;

  /// Placeholder rows while the reciter's tracks load, clipped to the
  /// space left on short screens.
  static Widget skeleton() => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.all(AppSpacing.screenMargin),
    child: LoadingSkeleton.list(count: 6, height: AppSpacing.controlHeight),
  );

  @override
  State<SurahAudioList> createState() => _SurahAudioListState();
}

class _SurahAudioListState extends State<SurahAudioList> {
  final RevealWindow _reveal = RevealWindow();

  @override
  Widget build(BuildContext context) {
    _reveal.closeAfterFrame();
    return ListView.builder(
      controller: widget.controller,
      itemExtent: SurahAudioList.itemExtent,
      padding: EdgeInsets.only(bottom: widget.bottomPadding),
      itemCount: widget.tracks.length,
      itemBuilder: (context, index) {
        final track = widget.tracks[index];
        final isDownloaded = widget.downloaded.contains(track.chapterId);
        return EntranceReveal(
          index: index,
          enabled: _reveal.isOpen,
          child: _SurahAudioTile(
            track: track,
            isDownloaded: isDownloaded,
            canPlay: isDownloaded || (track.isAvailable && !widget.offline),
            playback: widget.playbackOf(track.chapterId),
            onPlay: () => widget.onPlay(track),
            onDelete: isDownloaded ? () => widget.onDelete(track) : null,
          ),
        );
      },
    );
  }
}

class _SurahAudioTile extends StatelessWidget {
  const _SurahAudioTile({
    required this.track,
    required this.isDownloaded,
    required this.canPlay,
    required this.playback,
    required this.onPlay,
    required this.onDelete,
  });

  final FullSurahTrack track;
  final bool isDownloaded;
  final bool canPlay;
  final RowPlayback playback;
  final VoidCallback onPlay;
  final VoidCallback? onDelete;

  static const double _currentFillAlpha = 0.12;
  static const double _disabledOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final current = playback.current;
    final size = formatAudioSize(track.fileSize);
    final status = isDownloaded
        ? l10n.availableOffline
        : track.isAvailable
        ? null
        : l10n.audioUnavailable;
    return Semantics(
      button: canPlay,
      enabled: canPlay,
      selected: current,
      label: [track.name, ?status].join(', '),
      hint: canPlay
          ? [
              playback.playing ? l10n.pauseAudio : l10n.playSurah(track.name),
              if (onDelete != null) l10n.audioDownloadedHint,
            ].join('. ')
          : null,
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: canPlay ? 1 : _disabledOpacity,
        duration: AppMotion.of(context, AppMotion.standard),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: canPlay ? onPlay : null,
            onLongPress: onDelete,
            child: AnimatedContainer(
              duration: AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.curve,
              margin: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space8,
                vertical: AppSpacing.space2,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space8,
              ),
              decoration: BoxDecoration(
                color: current
                    ? palette.accentPositive.withValues(
                        alpha: _currentFillAlpha,
                      )
                    : palette.accentPositive.withValues(alpha: 0),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  SurahNumberBadge(number: track.chapterId),
                  const SizedBox(width: AppSpacing.space12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            color: current
                                ? palette.accentPositive
                                : palette.textPrimary,
                          ),
                        ),
                        Row(
                          children: [
                            _StatusIcon(
                              isDownloaded: isDownloaded,
                              isAvailable: track.isAvailable,
                            ),
                            Flexible(
                              child: Text(
                                status ?? size ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(
                                  color: isDownloaded
                                      ? palette.accentPositive
                                      : palette.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space8),
                  Text(
                    track.arabicName,
                    textDirection: TextDirection.rtl,
                    style: AppTypography.arabicTitle.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space4),
                  _PlayGlyph(playback: playback, enabled: canPlay),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary download state: downloaded or unavailable; nothing otherwise.
class _StatusIcon extends StatelessWidget {
  const _StatusIcon({required this.isDownloaded, required this.isAvailable});

  final bool isDownloaded;
  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    if (!isDownloaded && isAvailable) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.space4),
      child: Icon(
        isDownloaded ? Icons.offline_pin_rounded : Icons.cloud_off_rounded,
        size: AppIconSize.xs,
        color: isDownloaded ? palette.accentPositive : palette.textMuted,
      ),
    );
  }
}

/// Play / pause / loading glyph of a row (the row itself is the button).
class _PlayGlyph extends StatelessWidget {
  const _PlayGlyph({required this.playback, required this.enabled});

  final RowPlayback playback;
  final bool enabled;

  static const double _idleAlpha = 0.14;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final current = playback.current;
    final Widget glyph = playback.loading
        ? Padding(
            key: const ValueKey('loading'),
            padding: const EdgeInsets.all(AppSpacing.space8),
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.space2,
              color: palette.buttonFilledFg,
            ),
          )
        : Icon(
            playback.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey(playback.playing),
            color: current ? palette.buttonFilledFg : palette.accentPositive,
          );
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      width: AppIconSize.disc,
      height: AppIconSize.disc,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: current
            ? palette.accentPositive
            : palette.accentPositive.withValues(
                alpha: enabled ? _idleAlpha : 0,
              ),
      ),
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.fast),
        transitionBuilder: (child, animation) =>
            AppMotion.fadeScaleTransition(animation: animation, child: child),
        child: glyph,
      ),
    );
  }
}
