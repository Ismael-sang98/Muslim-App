import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Heading of a settings group (docs/05_UI_UX_DESIGN.md §2): 18 px icon and
/// uppercase `overline`, both in the theme accent (`accentPositive`, the same
/// for every section — ADR 0004), `space24` above.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.label, required this.icon});

  final String label;
  final IconData icon;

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
              child: Icon(
                icon,
                size: AppIconSize.sm,
                color: palette.accentPositive,
              ),
            ),
            const SizedBox(width: AppSpacing.space8),
            Expanded(
              child: Text(
                label.toUpperCase(),
                style: AppTypography.overline.copyWith(
                  color: palette.accentPositive,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
