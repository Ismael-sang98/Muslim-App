import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/download_queue_notifier.dart';
import '../../domain/download_queue.dart';

/// State of the native queue: what it does, overall progress, pause /
/// resume and cancel (docs/05 §3 QuranDownloads, docs/03 §2.6).
class QueueStatusCard extends StatelessWidget {
  const QueueStatusCard({
    super.key,
    required this.queue,
    required this.onPause,
    required this.onResume,
    required this.onCancel,
  });

  final DownloadQueueState queue;
  final VoidCallback onPause;
  final VoidCallback onResume;

  /// Cancels the queue, or dismisses the « complete » summary.
  final VoidCallback onCancel;

  static const double _trackHeight = 4;
  static const double _trackAlpha = 0.14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final (icon, color, title) = _headline(l10n, palette);
    final percent = (queue.fraction * 100).round();
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.cardPadding,
        AppSpacing.space12,
        AppSpacing.space4,
        AppSpacing.space4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotion.standard),
                transitionBuilder: (child, animation) =>
                    AppMotion.fadeScaleTransition(
                      animation: animation,
                      child: child,
                    ),
                child: Icon(
                  icon,
                  key: ValueKey(icon),
                  color: color,
                  size: AppIconSize.md,
                ),
              ),
              const SizedBox(width: AppSpacing.space8),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleSmall.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.space12),
                child: Text(
                  '$percent %',
                  style: AppTypography.label.copyWith(
                    color: palette.accentPositive,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space8),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.space12),
            // Glides between two polls instead of jumping every 700 ms.
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: queue.fraction),
              duration: AppMotion.of(context, AppMotion.page),
              curve: AppMotion.curve,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: _trackHeight,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                color: color,
                backgroundColor: palette.textPrimary.withValues(
                  alpha: _trackAlpha,
                ),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.batchDownloadCount(queue.completed, queue.total),
                  style: AppTypography.caption.copyWith(
                    color: palette.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (!queue.isComplete)
                IconButton(
                  tooltip: queue.status.isHalted
                      ? l10n.resumeDownloads
                      : l10n.pauseDownloads,
                  onPressed: queue.status.isHalted ? onResume : onPause,
                  color: palette.accentPositive,
                  icon: AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.fast),
                    child: Icon(
                      queue.status.isHalted
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      key: ValueKey(queue.status.isHalted),
                    ),
                  ),
                ),
              IconButton(
                tooltip: queue.isComplete
                    ? l10n.close
                    : l10n.cancelAllDownloads,
                onPressed: onCancel,
                color: queue.isComplete
                    ? palette.textSecondary
                    : AppColors.danger,
                icon: Icon(
                  queue.isComplete
                      ? Icons.close_rounded
                      : Icons.stop_circle_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  (IconData, Color, String) _headline(
    AppLocalizations l10n,
    AppPalette palette,
  ) {
    if (queue.isComplete) {
      return (
        Icons.check_circle_rounded,
        palette.accentPositive,
        l10n.downloadQueueCompleted(queue.completed),
      );
    }
    return switch (queue.status) {
      DownloadQueueStatus.waitingWifi => (
        Icons.wifi_off_rounded,
        palette.textSecondary,
        l10n.waitingForWifi,
      ),
      DownloadQueueStatus.error => (
        Icons.error_outline_rounded,
        AppColors.danger,
        l10n.downloadPausedAfterError,
      ),
      DownloadQueueStatus.paused => (
        Icons.pause_circle_outline_rounded,
        palette.textSecondary,
        l10n.downloadQueuePaused,
      ),
      _ => (
        Icons.downloading_rounded,
        palette.accentPositive,
        queue.current?.name ?? l10n.downloadQueue,
      ),
    };
  }
}

/// The queue card, sliding in and out with the queue; the only part of the
/// screen that rebuilds on every poll.
class QueueSection extends ConsumerWidget {
  const QueueSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(downloadQueueProvider);
    final notifier = ref.read(downloadQueueProvider.notifier);
    return AnimatedSize(
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.standard),
        transitionBuilder: (child, animation) =>
            AppMotion.fadeScaleTransition(animation: animation, child: child),
        child: !queue.isVisible
            ? const SizedBox(width: double.infinity)
            : Padding(
                key: const ValueKey('queue'),
                padding: const EdgeInsets.only(top: AppSpacing.cardGap),
                child: QueueStatusCard(
                  queue: queue,
                  onPause: () => unawaited(notifier.pause()),
                  onResume: () => unawaited(notifier.resume()),
                  onCancel: () => unawaited(notifier.cancel()),
                ),
              ),
      ),
    );
  }
}
