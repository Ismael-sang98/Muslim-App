import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import '../theme/user_theme_scope.dart';
import 'blob_background.dart';

/// Scaffold of migrated screens (docs/05_UI_UX_DESIGN.md §2): the themed
/// [BlobBackground] under a top [SafeArea].
///
/// Re-applies the user's theme over the app-wide dark default (ADR 0003):
/// read `Theme`/`AppPalette` from a context **below** it (a child widget or
/// a `Builder`), never from the screen's own build context.
///
/// Inside `MainShell` ([inShell]), the body keeps `space96` clear above the
/// navigation bar.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.inShell = false,
    this.appBar,
  });

  final Widget body;
  final bool inShell;
  final PreferredSizeWidget? appBar;

  @override
  Widget build(BuildContext context) {
    return Theme(data: UserThemeScope.of(context), child: _scaffold());
  }

  Widget _scaffold() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: appBar,
      body: Stack(
        children: [
          const Positioned.fill(child: BlobBackground()),
          SafeArea(
            bottom: !inShell,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: inShell ? AppSpacing.space96 : 0,
              ),
              child: body,
            ),
          ),
        ],
      ),
    );
  }
}
