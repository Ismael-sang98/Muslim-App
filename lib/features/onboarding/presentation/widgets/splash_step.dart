import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/app_localizations.dart';
import 'onboarding_page.dart';

/// Step 0: logo and « COMMENCER » (docs/05 §3 Onboarding).
class SplashStep extends StatelessWidget {
  const SplashStep({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final entrance = AppMotion.of(context, AppMotion.entrance);
    return OnboardingPage(
      child: Column(
        children: [
          const Spacer(),
          Image.asset(
                'assets/Logo.png',
                height: AppArtwork.splashLogo,
                fit: BoxFit.contain,
                color: AppPalette.of(context).artworkTint,
                colorBlendMode: BlendMode.srcIn,
              )
              .animate()
              .fadeIn(duration: entrance, curve: AppMotion.curve)
              .slideY(
                begin: -AppMotion.entranceRise,
                duration: entrance,
                curve: AppMotion.curve,
              ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space24),
            child:
                PrimaryButton(
                      label: AppLocalizations.of(
                        context,
                      ).startApp.toUpperCase(),
                      onPressed: onStart,
                    )
                    .animate(delay: AppMotion.stagger(3))
                    .fadeIn(duration: entrance, curve: AppMotion.curve)
                    .slideY(
                      begin: AppMotion.entranceRise,
                      duration: entrance,
                      curve: AppMotion.curve,
                    ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}
