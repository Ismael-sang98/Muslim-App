import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// Common frame of the onboarding steps: the mosque silhouette at the
/// bottom, never intercepting taps.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Image.asset(
                  'assets/lg.png',
                  fit: BoxFit.fitWidth,
                  color: AppPalette.of(context).silhouetteTint,
                  colorBlendMode: BlendMode.srcIn,
                ),
              ),
            ),
          ),
          // Full size: a step without full-width content (completing)
          // would otherwise shrink to its text and sit top-left.
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}
