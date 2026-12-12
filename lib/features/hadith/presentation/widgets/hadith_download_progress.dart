import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/hadith_edition_notifier.dart';

/// First download of an edition (ADR 0008): share received, or an
/// indeterminate bar while the size is unknown, and why it is worth the wait.
/// A cache read ends before the first report, so it never shows.
class HadithDownloadProgress extends ConsumerWidget {
  const HadithDownloadProgress({super.key, required this.editionKey});

  final HadithEditionKey editionKey;

  static const double _trackHeight = 4;
  static const double _trackAlpha = 0.14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(hadithDownloadProgressProvider(editionKey));
    if (status == null) return const SizedBox.shrink();
    final fraction = status.fraction;
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final percent = fraction == null ? null : (fraction * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            percent == null
                ? l10n.hadithDownloading
                : l10n.hadithDownloadingPercent(percent),
            style: AppTypography.label.copyWith(
              color: palette.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: AppSpacing.space8),
          _Bar(
            fraction: fraction,
            color: palette.accentPositive,
            track: palette.textPrimary.withValues(alpha: _trackAlpha),
          ),
          const SizedBox(height: AppSpacing.space8),
          Text(
            l10n.hadithDownloadOnce,
            style: AppTypography.caption.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double? fraction;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final target = fraction;
    Widget bar(double? value) => LinearProgressIndicator(
      value: value,
      minHeight: HadithDownloadProgress._trackHeight,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      color: color,
      backgroundColor: track,
    );
    if (target == null) return bar(null);
    // Glides between two reports instead of jumping.
    return TweenAnimationBuilder<double>(
      tween: Tween(end: target),
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      builder: (context, value, _) => bar(value),
    );
  }
}
