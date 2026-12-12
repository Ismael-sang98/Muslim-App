import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import 'onboarding_page.dart';

/// Step 2: welcome text and a spinner while the district is saved.
class LoadingStep extends StatelessWidget {
  const LoadingStep({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final entrance = AppMotion.of(context, AppMotion.entrance);
    return OnboardingPage(
      child: Column(
        children: [
          const Spacer(),
          Text(
            AppLocalizations.of(context).welcome,
            style: AppTypography.display.copyWith(color: palette.textPrimary),
            textAlign: TextAlign.center,
          ).animate().fadeIn(duration: entrance, curve: AppMotion.curve),
          const SizedBox(height: AppSpacing.space24),
          SizedBox.square(
            dimension: AppArtwork.loader,
            child: CircularProgressIndicator(
              color: palette.textPrimary,
              strokeWidth: 3,
            ),
          ).animate(delay: AppMotion.fast).fadeIn(duration: entrance),
          const Spacer(),
        ],
      ),
    );
  }
}
