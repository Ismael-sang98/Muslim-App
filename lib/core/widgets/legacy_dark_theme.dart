import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_theme.dart';

/// Renders its subtree with the dark theme, whatever the user's mode
/// (ADR 0003). `NamazVaktiApp` installs it around the navigator so every
/// screen not migrated yet — and the dialogs and sheets it opens — keeps its
/// hard-coded white text readable in light mode.
class LegacyDarkTheme extends StatelessWidget {
  const LegacyDarkTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Theme(data: AppTheme.darkTheme, child: child);
}

/// Replaces the former `GradientScaffold` for screens not migrated yet
/// (ADR 0003): transparent scaffold over the dark background gradient,
/// rendered with [LegacyDarkTheme]. Migrated screens use `AppScaffold`.
class LegacyScaffold extends StatelessWidget {
  const LegacyScaffold({super.key, required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) {
    return LegacyDarkTheme(
      child: Builder(
        builder: (context) {
          final palette = AppPalette.of(context);
          return Scaffold(
            backgroundColor: Colors.transparent,
            extendBody: true,
            body: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    palette.backgroundGradientTop,
                    palette.backgroundGradientBottom,
                  ],
                ),
              ),
              child: SizedBox.expand(child: body),
            ),
          );
        },
      ),
    );
  }
}
