import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Kind of [StatusBanner] (docs/05_UI_UX_DESIGN.md §2).
enum StatusBannerVariant {
  /// Needs action, e.g. exact alarms disabled (`warningAmber`).
  warning,

  /// Cached content shown while offline.
  offline,

  /// Neutral information, e.g. approximate location.
  info,
}

/// Full-width message strip: icon + `bodySmall` text, radius `md`.
/// When [onTap] is set the whole strip is a button.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.variant = StatusBannerVariant.info,
    this.onTap,
  });

  final String message;
  final StatusBannerVariant variant;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final (background, foreground, iconColor, icon) = switch (variant) {
      StatusBannerVariant.warning => (
        AppColors.warningAmber,
        AppColors.white,
        AppColors.white,
        Icons.warning_amber_rounded,
      ),
      StatusBannerVariant.offline => (
        palette.glassFill,
        palette.textPrimary,
        palette.textSecondary,
        Icons.cloud_off_rounded,
      ),
      StatusBannerVariant.info => (
        palette.glassFill,
        palette.textPrimary,
        palette.accentPositive,
        Icons.info_outline_rounded,
      ),
    };
    final tap = onTap;
    final radius = BorderRadius.circular(AppRadius.md);
    return Semantics(
      button: tap != null,
      liveRegion: variant == StatusBannerVariant.warning,
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          onTap: tap,
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.space12),
              child: Row(
                children: [
                  Icon(icon, color: iconColor, size: AppIconSize.md),
                  const SizedBox(width: AppSpacing.space12),
                  Expanded(
                    child: Text(
                      message,
                      style: AppTypography.bodySmall.copyWith(
                        color: foreground,
                      ),
                    ),
                  ),
                  if (tap != null)
                    Icon(
                      Icons.chevron_right_rounded,
                      color: iconColor,
                      size: AppIconSize.md,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
