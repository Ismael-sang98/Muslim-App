import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Small informational chip (radius `sm`, `caption` text) behind
/// `OfflineBadge` and `FallbackBadge`. Not interactive.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.glassFill,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: palette.glassBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space8,
          vertical: AppSpacing.space4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                icon,
                size: AppIconSize.xs,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.space4),
            Flexible(
              child: Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: palette.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
