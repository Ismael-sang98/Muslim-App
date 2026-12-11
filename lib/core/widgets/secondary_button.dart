import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import 'primary_button.dart';

/// Outlined secondary action: same geometry as [PrimaryButton], 1.5 px rim in
/// `textPrimary` at 60 %.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.shape = AppButtonShape.pill,
    this.loading = false,
    this.icon,
    this.expand = true,
  });

  /// Border width of the outline.
  static const double borderWidth = 1.5;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonShape shape;
  final bool loading;
  final IconData? icon;

  /// Fills the available width; `false` sizes the button to its label.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onPressed != null;
    final foreground = palette.textPrimary;
    return Semantics(
      label: loading ? label : null,
      child: Opacity(
        opacity: enabled || loading ? 1 : appButtonDisabledOpacity,
        child: SizedBox(
          width: expand ? double.infinity : null,
          height: AppSpacing.controlHeight,
          child: OutlinedButton(
            onPressed: loading ? null : onPressed,
            style: OutlinedButton.styleFrom(
              foregroundColor: foreground,
              disabledForegroundColor: foreground,
              side: BorderSide(
                color: foreground.withValues(alpha: 0.6),
                width: borderWidth,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(shape.radius),
              ),
              textStyle: AppTypography.titleSmall,
            ),
            child: loading
                ? SizedBox.square(
                    dimension: appButtonSpinnerSize,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  )
                : AppButtonLabel(label: label, icon: icon),
          ),
        ),
      ),
    );
  }
}
