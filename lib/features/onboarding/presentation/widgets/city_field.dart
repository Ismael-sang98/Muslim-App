import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../core/widgets/primary_button.dart';

/// Labelled picker field of the city step: shows [value] or [placeholder];
/// disabled (dimmed, not tappable) when [onTap] is `null`.
class CityField extends StatelessWidget {
  const CityField({
    super.key,
    required this.label,
    required this.icon,
    required this.placeholder,
    required this.value,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String placeholder;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final current = value;
    final hasValue = current != null && current.isNotEmpty;
    final enabled = onTap != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Announced once, by the field below.
        ExcludeSemantics(
          child: Text(
            label,
            style: AppTypography.body.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.space8),
        Semantics(
          button: true,
          enabled: enabled,
          label: label,
          value: hasValue ? current : placeholder,
          excludeSemantics: true,
          child: Opacity(
            opacity: enabled ? 1 : appButtonDisabledOpacity,
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: PressableScale(
                child: SizedBox(
                  height: AppSpacing.controlHeight,
                  child: GlassCard(
                    radius: AppRadius.md,
                    borderColor: hasValue ? palette.accentPositive : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space16,
                    ),
                    child: Row(
                      children: [
                        Icon(icon, color: palette.textSecondary),
                        const SizedBox(width: AppSpacing.space12),
                        Expanded(
                          child: Text(
                            hasValue ? current : placeholder,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body.copyWith(
                              color: hasValue
                                  ? palette.textPrimary
                                  : palette.textMuted,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: palette.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
