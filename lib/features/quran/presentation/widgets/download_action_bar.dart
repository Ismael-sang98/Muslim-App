import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/download_rules.dart';
import 'player_surface.dart';

/// Always-visible bottom bar (ADR 0004): select the visible surahs, delete
/// everything, download the selection — disabled while nothing is selected.
class DownloadActionBar extends StatelessWidget {
  const DownloadActionBar({
    super.key,
    required this.selectedCount,
    required this.selectedBytes,
    required this.onSelectVisible,
    required this.onClearSelection,
    required this.onDeleteAll,
    required this.onDownload,
  });

  final int selectedCount;
  final int selectedBytes;

  /// `null` disables each action.
  final VoidCallback? onSelectVisible;
  final VoidCallback? onClearSelection;
  final VoidCallback? onDeleteAll;
  final VoidCallback? onDownload;

  /// The surface is deep green in both themes (like the players).
  static const Color _foreground = AppColors.white;
  static const Color _accent = AppColors.brandGreenLight;
  static const double _mutedAlpha = 0.7;
  static const double _disabledAlpha = 0.38;
  static const double _disabledFillAlpha = 0.12;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final disabled = _foreground.withValues(alpha: _disabledAlpha);
    final summary = selectedCount == 0
        ? l10n.selectedSurahsCount(0)
        : '${l10n.selectedSurahsCount(selectedCount)} · '
              '${formatStorageSize(selectedBytes)}';
    final clearing = selectedCount > 0;
    return PlayerSurface(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space4,
            AppSpacing.space8,
            AppSpacing.space12,
            AppSpacing.space8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.space12),
                child: Semantics(
                  liveRegion: true,
                  child: AnimatedSwitcher(
                    duration: AppMotion.of(context, AppMotion.fast),
                    child: Text(
                      summary,
                      key: ValueKey(summary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        color: clearing
                            ? _accent
                            : _foreground.withValues(alpha: _mutedAlpha),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: clearing ? l10n.deselectAll : l10n.selectAll,
                    onPressed: clearing ? onClearSelection : onSelectVisible,
                    color: _foreground,
                    disabledColor: disabled,
                    icon: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.fast),
                      child: Icon(
                        clearing
                            ? Icons.deselect_rounded
                            : Icons.library_add_check_outlined,
                        key: ValueKey(clearing),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.deleteAllDownloads,
                    onPressed: onDeleteAll,
                    color: _foreground,
                    disabledColor: disabled,
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: onDownload,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, AppSpacing.minTouchTarget),
                      backgroundColor: _accent,
                      foregroundColor: AppColors.brandGreenDeep,
                      disabledBackgroundColor: _foreground.withValues(
                        alpha: _disabledFillAlpha,
                      ),
                      disabledForegroundColor: disabled,
                    ),
                    icon: const Icon(
                      Icons.download_rounded,
                      size: AppIconSize.sm,
                    ),
                    label: Text(l10n.download),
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
