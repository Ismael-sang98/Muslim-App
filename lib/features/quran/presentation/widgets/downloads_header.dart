import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/toggle_tile.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/download_rules.dart';

/// Offline summary (surahs, used space) and the « Wi-Fi only » rule
/// (docs/05 §3 QuranDownloads).
class DownloadsHeader extends StatelessWidget {
  const DownloadsHeader({
    super.key,
    required this.downloadedCount,
    required this.storageBytes,
    required this.loading,
    required this.wifiOnly,
    required this.onWifiOnlyChanged,
  });

  final int downloadedCount;
  final int storageBytes;
  final bool loading;
  final bool wifiOnly;

  /// `null` while a queue runs: the rule cannot change mid-batch.
  final ValueChanged<bool>? onWifiOnlyChanged;

  static const double _discAlpha = 0.16;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final count = loading
        ? l10n.loading
        : l10n.downloadedSurahsCount(downloadedCount);
    return GlassCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.cardPadding,
        vertical: AppSpacing.space4,
      ),
      child: Column(
        children: [
          MergeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSpacing.controlHeight,
              ),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: AppIconSize.disc,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.accentPositive.withValues(
                          alpha: _discAlpha,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      child: Icon(
                        Icons.offline_pin_rounded,
                        color: palette.accentPositive,
                        size: AppIconSize.md,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedSwitcher(
                          duration: AppMotion.of(context, AppMotion.fast),
                          child: Text(
                            count,
                            key: ValueKey(count),
                            style: AppTypography.body.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          l10n.storageUsed(formatStorageSize(storageBytes)),
                          style: AppTypography.bodySmall.copyWith(
                            color: palette.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: AppSpacing.space8, color: palette.divider),
          ToggleTile(
            icon: Icons.wifi_rounded,
            color: palette.accentPositive,
            title: l10n.wifiOnlyDownloads,
            subtitle: l10n.wifiOnlyDownloadsDescription,
            value: wifiOnly,
            onChanged: onWifiOnlyChanged,
          ),
        ],
      ),
    );
  }
}
