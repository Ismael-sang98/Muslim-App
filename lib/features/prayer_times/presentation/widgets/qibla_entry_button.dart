import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../qibla/presentation/screens/qibla_screen.dart';

/// Opens the Qibla compass (docs/05 §3 `PrayerHome`).
class QiblaEntryButton extends StatelessWidget {
  const QiblaEntryButton({super.key});

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      child: Semantics(
        button: true,
        child: GlassCard(
          radius: AppRadius.lg,
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const QiblaScreen()),
              ),
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.cardPadding),
                child: _QiblaRow(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QiblaRow extends StatelessWidget {
  const _QiblaRow();

  static const double _discAlpha = 0.2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return Row(
      children: [
        Container(
          width: AppIconSize.disc,
          height: AppIconSize.disc,
          decoration: BoxDecoration(
            color: palette.accentPositive.withValues(alpha: _discAlpha),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.explore_rounded,
            size: AppIconSize.md,
            color: palette.accentPositive,
          ),
        ),
        const SizedBox(width: AppSpacing.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.qiblaDirection,
                style: AppTypography.titleSmall.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              Text(
                l10n.qiblaSubtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: palette.textMuted),
      ],
    );
  }
}
