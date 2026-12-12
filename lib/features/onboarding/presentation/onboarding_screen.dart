import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../application/onboarding_notifier.dart';
import 'widgets/city_step.dart';
import 'widgets/loading_step.dart';
import 'widgets/splash_step.dart';

/// First launch (docs/01 M4): splash, city selection, completing. The step
/// comes from [onboardingProvider]; this widget only animates the pages.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(onboardingProvider.select((state) => state.step), (_, step) {
      if (!_pages.hasClients) return;
      final duration = AppMotion.of(context, AppMotion.page);
      if (duration == Duration.zero) {
        _pages.jumpToPage(step.index);
      } else {
        _pages.animateToPage(
          step.index,
          duration: duration,
          curve: AppMotion.emphasizedCurve,
        );
      }
    });
    final notifier = ref.read(onboardingProvider.notifier);
    // Each step keeps its own top inset (OnboardingPage) and lets the
    // silhouette reach the bottom edge, so the pages sit outside SafeArea.
    return AppScaffold(
      safeArea: false,
      body: PageView(
        controller: _pages,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          SplashStep(onStart: notifier.start),
          const CityStep(),
          const LoadingStep(),
        ],
      ),
    );
  }
}
