import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_motion.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/user_theme_scope.dart';
import '../core/widgets/legacy_dark_theme.dart';
import '../features/onboarding/application/onboarding_notifier.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/settings/application/settings_notifier.dart';
import '../l10n/app_localizations.dart';
import 'main_shell.dart';

class NamazVaktiApp extends ConsumerWidget {
  const NamazVaktiApp({super.key});

  /// Brand name shown by the OS task switcher; not translated.
  static const String _appName = 'Muslim';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final onboardingDone = ref.watch(onboardingCompleteProvider);
    final locale = ref.watch(appLocaleProvider);

    return MaterialApp(
      title: _appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      themeAnimationDuration: AppMotion.standard,
      themeAnimationCurve: AppMotion.curve,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      // Screens not migrated to the design tokens render dark whatever the
      // mode; AppScaffold restores the user's theme (ADR 0003).
      builder: (context, child) => UserThemeScope(
        theme: Theme.of(context),
        child: LegacyDarkTheme(child: child!),
      ),
      home: onboardingDone ? const MainShell() : const OnboardingScreen(),
    );
  }
}
