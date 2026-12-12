import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../l10n/app_localizations.dart';

/// « Continue where you left off · #n » above a collection being browsed.
class ResumeHadithBanner extends StatelessWidget {
  const ResumeHadithBanner({
    super.key,
    required this.number,
    required this.onTap,
  });

  final int number;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);
    return GlassCard(
      radius: AppRadius.lg,
      blur: GlassCard.blurSubtle,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.cardPadding,
              vertical: AppSpacing.space12,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  size: AppIconSize.md,
                  color: palette.accentPositive,
                ),
                const SizedBox(width: AppSpacing.space12),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).resumeReadingAt(number),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppIconSize.md,
                  color: palette.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
