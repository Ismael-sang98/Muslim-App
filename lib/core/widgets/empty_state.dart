import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'secondary_button.dart';

/// Centered placeholder for an empty list or a blocked screen
/// (docs/05_UI_UX_DESIGN.md §2): 48 px icon, `title`, optional `body`
/// message and one optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final detail = message;
    final label = actionLabel;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.space32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Icon(
                  icon,
                  size: AppIconSize.xl,
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: AppSpacing.space16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(color: palette.textPrimary),
              ),
              if (detail != null) ...[
                const SizedBox(height: AppSpacing.space8),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
              if (label != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.space24),
                SecondaryButton(
                  label: label,
                  onPressed: onAction,
                  expand: false,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
