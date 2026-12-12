import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'blob_background.dart';

/// Scaffold of every screen (docs/05_UI_UX_DESIGN.md §2): the themed
/// [BlobBackground] under a top [SafeArea].
///
/// Inside `MainShell` ([inShell]), the body keeps `space96` clear above the
/// navigation bar.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.inShell = false,
    this.appBar,
    this.safeArea = true,
  });

  final Widget body;
  final bool inShell;
  final PreferredSizeWidget? appBar;

  /// `false` for screens that manage their own insets (onboarding).
  final bool safeArea;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      extendBodyBehindAppBar: true,
      appBar: appBar,
      body: Stack(
        children: [
          const Positioned.fill(child: BlobBackground()),
          SafeArea(
            top: safeArea,
            bottom: safeArea && !inShell,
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
