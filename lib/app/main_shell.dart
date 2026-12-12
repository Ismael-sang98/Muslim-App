import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/onboarding/application/onboarding_permissions.dart';
import '../features/prayer_times/presentation/screens/prayer_home_screen.dart';
import '../features/hub/presentation/hub_screen.dart';
import '../features/quran/presentation/screens/quran_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'app_tab.dart';
import 'widgets/app_bottom_nav.dart';
import 'widgets/fade_indexed_stack.dart';

/// Root of the app once onboarding is done: the four tabs and the
/// navigation bar.
///
/// Every tab stays mounted, so its state (scroll position, loaded data)
/// survives a round trip (DEF-10). Switching only cross-fades opacity.
///
/// Its first frame runs the permission requests deferred by onboarding
/// (`pendingOnboardingPermissions`, docs/03 §2.2).
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  static const _screens = <AppTab, Widget>{
    AppTab.home: PrayerHomeScreen(),
    AppTab.quran: QuranScreen(),
    AppTab.explore: HubScreen(),
    AppTab.settings: SettingsScreen(),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(pendingOnboardingPermissionsProvider.notifier).runIfPending(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(activeTabProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: FadeIndexedStack(
        index: active.index,
        children: [for (final tab in AppTab.values) _screens[tab]!],
      ),
      bottomNavigationBar: AppBottomNav(
        active: active,
        onSelect: ref.read(activeTabProvider.notifier).select,
      ),
    );
  }
}
