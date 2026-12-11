import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Heading of a settings group (docs/05_UI_UX_DESIGN.md §2): 18 px icon in
/// the section colour + uppercase `overline`, `space24` above.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;

  /// Section colour (`AppColors.section*`).
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.space24,
        bottom: AppSpacing.space8,
        left: AppSpacing.space4,
      ),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(icon, size: AppIconSize.sm, color: color),
            ),
            const SizedBox(width: AppSpacing.space8),
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: AppTypography.overline.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
