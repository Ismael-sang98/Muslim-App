import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';

/// The four tabs of `MainShell`, in display order.
enum AppTab {
  home(Icons.home_rounded),
  quran(Icons.auto_stories),
  explore(Icons.menu_open),
  settings(Icons.settings_rounded);

  const AppTab(this.icon);

  final IconData icon;

  /// Localized name, announced by screen readers and shown as tooltip.
  String label(AppLocalizations l10n) => switch (this) {
    AppTab.home => l10n.navHome,
    AppTab.quran => l10n.navQuran,
    AppTab.explore => l10n.navExplore,
    AppTab.settings => l10n.navSettings,
  };
}

/// Currently displayed tab of `MainShell`.
class ActiveTabNotifier extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.home;

  void select(AppTab tab) => state = tab;
}

final activeTabProvider = NotifierProvider<ActiveTabNotifier, AppTab>(
  ActiveTabNotifier.new,
);
