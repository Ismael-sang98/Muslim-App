/// Spacing scale on a 4 px grid (docs/05_UI_UX_DESIGN.md §1.6).
abstract final class AppSpacing {
  static const double space2 = 2;
  static const double space4 = 4;
  static const double space6 = 6;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space40 = 40;

  /// Clearance below content shown inside `MainShell` (navigation bar).
  static const double space96 = 96;

  /// Horizontal screen margin.
  static const double screenMargin = space16;

  /// Gap between cards.
  static const double cardGap = space12;

  /// Inner padding of a card.
  static const double cardPadding = space16;

  /// Minimum touch target (A11Y-02).
  static const double minTouchTarget = 48;

  /// Height of buttons and list rows.
  static const double controlHeight = 56;

  /// Navigation bar height above the bottom inset.
  static const double navBarHeight = 64;

  /// Navigation bar touch target width.
  static const double navItemWidth = 72;

  /// Max content width on tablets (PLAT-03).
  static const double maxContentWidth = 600;
}

/// Corner radius scale (docs/05_UI_UX_DESIGN.md §1.7).
abstract final class AppRadius {
  /// Progress bars, handles.
  static const double xs = 4;

  /// Chips, badges.
  static const double sm = 8;

  /// Fields, rectangular buttons, list tiles.
  static const double md = 12;

  /// Small cards, Qibla button.
  static const double lg = 16;

  /// Standard cards, default `GlassCard`, settings groups.
  static const double xl = 20;

  /// Large cards, sheet top corners.
  static const double xxl = 24;

  /// Pill buttons.
  static const double pill = 999;

  /// Top corners of the navigation bar.
  static const double navTop = 32;
}

/// Icon sizes used by shared components.
abstract final class AppIconSize {
  static const double xs = 14;
  static const double sm = 18;
  static const double md = 20;
  static const double lg = 26;
  static const double xl = 48;

  /// Leading icon disc of settings tiles.
  static const double disc = 36;
}

/// Brand artwork heights (docs/05_UI_UX_DESIGN.md §3 Onboarding).
abstract final class AppArtwork {
  /// Logo of the onboarding splash.
  static const double splashLogo = 280;

  /// Logo above the city selection.
  static const double cityLogo = 180;

  /// Progress indicator of the completing step.
  static const double loader = 70;
}
