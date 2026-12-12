import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// One option of a [SegmentedChoice].
@immutable
class ChoiceOption<T> {
  const ChoiceOption(this.value, this.label, {this.icon, this.leading});

  final T value;
  final String label;
  final IconData? icon;

  /// Shown above the label instead of [icon] (e.g. a flag).
  final String? leading;
}

/// Exclusive choice between a few options (docs/05 §3 Settings: appearance,
/// language, reminder), in the theme accent.
class SegmentedChoice<T> extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<ChoiceOption<T>> options;
  final T selected;
  final ValueChanged<T> onSelected;

  static const double _selectedAlpha = 0.18;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        segments: [
          for (final option in options)
            ButtonSegment<T>(
              value: option.value,
              label: _Label(option: option),
            ),
        ],
        selected: {selected},
        onSelectionChanged: (values) => onSelected(values.single),
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size.fromHeight(AppSpacing.controlHeight),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          ),
          side: WidgetStatePropertyAll(BorderSide(color: palette.glassBorder)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? palette.accentPositive.withValues(alpha: _selectedAlpha)
                : Colors.transparent,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? palette.accentPositive
                : palette.textSecondary,
          ),
          textStyle: WidgetStatePropertyAll(AppTypography.label),
        ),
      ),
    );
  }
}

class _Label<T> extends StatelessWidget {
  const _Label({required this.option});

  final ChoiceOption<T> option;

  @override
  Widget build(BuildContext context) {
    final leading = option.leading;
    final icon = option.icon;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (leading != null)
          ExcludeSemantics(child: Text(leading, style: AppTypography.title))
        else if (icon != null)
          Icon(icon, size: AppIconSize.md),
        Text(option.label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ],
    );
  }
}
