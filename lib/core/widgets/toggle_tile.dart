import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Settings row with a switch (docs/05 §2 `ToggleTile`): 36 px icon disc in
/// [color] (the only place a per-item colour is allowed), title, optional
/// subtitle, and the theme switch — the same colour on every row.
class ToggleTile extends StatelessWidget {
  const ToggleTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Opacity of the icon disc fill.
  static const double _discAlpha = 0.16;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final sub = subtitle;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.controlHeight),
        child: Row(
          children: [
            SizedBox.square(
              dimension: AppIconSize.disc,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: _discAlpha),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(icon, color: color, size: AppIconSize.md),
              ),
            ),
            const SizedBox(width: AppSpacing.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.body.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  if (sub != null)
                    Text(
                      sub,
                      style: AppTypography.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
