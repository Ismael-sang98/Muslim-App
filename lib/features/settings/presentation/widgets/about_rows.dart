import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// "label …… value" row; the value is right-aligned and wraps right-aligned.
class AboutInfoRow extends StatelessWidget {
  const AboutInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.space8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: palette.accentPositive, size: AppIconSize.md),
            const SizedBox(width: AppSpacing.space12),
            Text(
              label,
              style: AppTypography.body.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(width: AppSpacing.space16),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: AppTypography.body.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Row opening an external link.
class AboutLinkRow extends StatelessWidget {
  const AboutLinkRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
        child: Row(
          children: [
            Icon(icon, color: palette.accentPositive, size: AppIconSize.md),
            const SizedBox(width: AppSpacing.space12),
            Expanded(
              child: Text(
                label,
                style: AppTypography.body.copyWith(color: palette.textPrimary),
              ),
            ),
            Icon(
              Icons.open_in_new_rounded,
              color: palette.textMuted,
              size: AppIconSize.sm,
            ),
          ],
        ),
      ),
    );
  }
}
