import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/download_queue_notifier.dart';
import '../../domain/audio_catalog.dart';
import '../../domain/audio_rules.dart';
import '../../domain/download_queue.dart';

/// One surah of the downloads list: a check to select it, or its offline /
/// queued / downloading state. Watches only its own slice of the queue, so
/// a 700 ms poll repaints the row being downloaded and nothing else.
class DownloadableSurahTile extends ConsumerWidget {
  const DownloadableSurahTile({
    super.key,
    required this.reciterId,
    required this.track,
    required this.downloaded,
    required this.selected,
    required this.onToggle,
    required this.onDelete,
  });

  /// Fixed row height: lets the list skip measuring 114 rows.
  static const double extent = 64;

  final int reciterId;
  final FullSurahTrack track;
  final bool downloaded;
  final bool selected;

  /// `null` when the surah cannot be selected now.
  final VoidCallback? onToggle;
  final VoidCallback? onDelete;

  static const double _selectedFillAlpha = 0.12;
  static const double _disabledOpacity = 0.45;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = ref.watch(
      downloadQueueProvider.select((queue) {
        final status = queue.rowStatus(reciterId, track.chapterId);
        return (
          status: status,
          progress: status == QueuedRowStatus.downloading
              ? queue.progress
              : 0.0,
        );
      }),
    );
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final duration = AppMotion.of(context, AppMotion.standard);
    final enabled = downloaded || track.isAvailable;
    final status = switch (row.status) {
      QueuedRowStatus.downloading =>
        '${l10n.downloadingNow} · ${(row.progress * 100).round()} %',
      QueuedRowStatus.waiting => l10n.queuedForDownload,
      QueuedRowStatus.none when downloaded => l10n.availableOffline,
      QueuedRowStatus.none when track.isAvailable =>
        formatAudioSize(track.fileSize) ?? '',
      QueuedRowStatus.none => l10n.audioUnavailable,
    };
    final accent = downloaded || row.status != QueuedRowStatus.none;
    return Semantics(
      checked: onToggle == null ? null : selected,
      enabled: enabled,
      label: '${track.chapterId}. ${track.name}, $status',
      child: AnimatedOpacity(
        opacity: enabled ? 1 : _disabledOpacity,
        duration: duration,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.curve,
              margin: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space8,
                vertical: AppSpacing.space2,
              ),
              padding: const EdgeInsets.only(left: AppSpacing.space8),
              decoration: BoxDecoration(
                color: palette.accentPositive.withValues(
                  alpha: selected ? _selectedFillAlpha : 0,
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: AppSpacing.space40,
                    child: Center(
                      child: _Leading(
                        status: row.status,
                        progress: row.progress,
                        downloaded: downloaded,
                        selected: selected,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space12),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${track.chapterId}. ${track.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.titleSmall.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: accent
                                  ? palette.accentPositive
                                  : palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space8),
                  ExcludeSemantics(
                    child: Text(
                      track.arabicName,
                      textDirection: TextDirection.rtl,
                      style: AppTypography.arabicTitle.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      tooltip: l10n.deleteDownload,
                      onPressed: onDelete,
                      color: palette.textSecondary,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        size: AppIconSize.md,
                      ),
                    )
                  else
                    const SizedBox(width: AppSpacing.space12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Check, offline pin, queued clock or a progress ring.
class _Leading extends StatelessWidget {
  const _Leading({
    required this.status,
    required this.progress,
    required this.downloaded,
    required this.selected,
  });

  final QueuedRowStatus status;
  final double progress;
  final bool downloaded;
  final bool selected;

  static const double _check = 22;
  static const double _ring = 22;
  static const double _ringStroke = 2.5;
  static const double _borderWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final Widget child = switch (status) {
      QueuedRowStatus.downloading => TweenAnimationBuilder<double>(
        key: const ValueKey('ring'),
        tween: Tween(end: progress),
        duration: AppMotion.of(context, AppMotion.page),
        curve: AppMotion.curve,
        builder: (_, value, _) => SizedBox.square(
          dimension: _ring,
          child: CircularProgressIndicator(
            value: value,
            strokeWidth: _ringStroke,
            color: palette.accentPositive,
          ),
        ),
      ),
      QueuedRowStatus.waiting => Icon(
        Icons.schedule_rounded,
        key: const ValueKey('queued'),
        color: palette.accentPositive,
        size: AppIconSize.md,
      ),
      QueuedRowStatus.none when downloaded => Icon(
        Icons.offline_pin_rounded,
        key: const ValueKey('offline'),
        color: palette.accentPositive,
        size: AppIconSize.lg,
      ),
      QueuedRowStatus.none => AnimatedContainer(
        key: const ValueKey('check'),
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.curve,
        width: _check,
        height: _check,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? palette.accentPositive : Colors.transparent,
          border: Border.all(
            color: selected ? palette.accentPositive : palette.textMuted,
            width: _borderWidth,
          ),
        ),
        child: AnimatedScale(
          scale: selected ? 1 : 0,
          duration: AppMotion.of(context, AppMotion.fast),
          curve: AppMotion.curve,
          child: Icon(
            Icons.check_rounded,
            color: palette.buttonFilledFg,
            size: AppIconSize.xs,
          ),
        ),
      ),
    };
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.standard),
      transitionBuilder: (child, animation) =>
          AppMotion.fadeScaleTransition(animation: animation, child: child),
      child: child,
    );
  }
}
