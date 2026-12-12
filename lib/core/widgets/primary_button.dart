import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Geometry shared by [PrimaryButton] and `SecondaryButton`
/// (docs/05_UI_UX_DESIGN.md §2).
enum AppButtonShape {
  /// Onboarding and hero actions.
  pill,

  /// Form actions.
  rect;

  double get radius => this == pill ? AppRadius.pill : AppRadius.md;
}

/// Opacity of a disabled button.
const double appButtonDisabledOpacity = 0.4;

/// Size of the in-button progress indicator.
const double appButtonSpinnerSize = 20;

/// Filled main action: 56 high, `buttonFilledBg/Fg`, `titleSmall` label.
///
/// [onPressed] `null` disables it; [loading] shows a spinner and ignores taps
/// while keeping the label for screen readers.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.shape = AppButtonShape.pill,
    this.loading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonShape shape;
  final bool loading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final enabled = onPressed != null;
    return Semantics(
      label: loading ? label : null,
      child: Opacity(
        opacity: enabled || loading ? 1 : appButtonDisabledOpacity,
        child: SizedBox(
          width: double.infinity,
          height: AppSpacing.controlHeight,
          child: ElevatedButton(
            onPressed: loading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: palette.buttonFilledBg,
              foregroundColor: palette.buttonFilledFg,
              disabledBackgroundColor: palette.buttonFilledBg,
              disabledForegroundColor: palette.buttonFilledFg,
              elevation: 0,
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
                      color: palette.buttonFilledFg,
                    ),
                  )
                : AppButtonLabel(label: label, icon: icon),
          ),
        ),
      ),
    );
  }
}

/// Label of a button, with an optional leading [icon].
class AppButtonLabel extends StatelessWidget {
  const AppButtonLabel({super.key, required this.label, this.icon});

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final text = Text(label, textAlign: TextAlign.center);
    final leading = icon;
    if (leading == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(leading, size: AppIconSize.md),
        const SizedBox(width: AppSpacing.space8),
        Flexible(child: text),
      ],
    );
  }
}
