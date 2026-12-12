import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/qibla_notifier.dart';

/// "Facing the Qibla" / "Turn your phone": a status, not a button (ADR 0004
/// §7) — no border, no shadow, no ink. Colour, icon and text change
/// together (A11Y-05).
class QiblaStatusBadge extends ConsumerWidget {
  const QiblaStatusBadge({super.key});

  static const double _alignedFillAlpha = 0.18;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aligned = ref.watch(qiblaAlignedProvider);
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final foreground = aligned ? palette.accentPositive : palette.textSecondary;
    final duration = AppMotion.of(context, AppMotion.standard);
    return Semantics(
      liveRegion: true,
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.curve,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space16,
          vertical: AppSpacing.space8,
        ),
        decoration: BoxDecoration(
          color: aligned
              ? palette.accentPositive.withValues(alpha: _alignedFillAlpha)
              : palette.glassFill,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: AppMotion.curve,
          switchOutCurve: AppMotion.exitCurve,
          transitionBuilder: (child, animation) =>
              AppMotion.fadeScaleTransition(animation: animation, child: child),
          child: Row(
            key: ValueKey(aligned),
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                aligned
                    ? Icons.check_circle_rounded
                    : Icons.screen_rotation_rounded,
                size: AppIconSize.sm,
                color: foreground,
              ),
              const SizedBox(width: AppSpacing.space8),
              Flexible(
                child: Text(
                  aligned ? l10n.facingQibla : l10n.rotatePhone,
                  style: AppTypography.label.copyWith(
                    color: foreground,
                    fontWeight: aligned ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
