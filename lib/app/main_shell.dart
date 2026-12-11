import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/prayer_times/presentation/screens/prayer_home_screen.dart';
import '../features/hub/hub_screen.dart';
import '../features/quran/quran_screen.dart';
import '../features/settings/settings_screen.dart';
import 'app_tab.dart';
import 'widgets/app_bottom_nav.dart';
import 'widgets/fade_indexed_stack.dart';

/// Root of the app once onboarding is done: the four tabs and the
/// navigation bar.
///
/// Every tab stays mounted, so its state (scroll position, loaded data)
/// survives a round trip (DEF-10). Switching only cross-fades opacity.
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const _screens = <AppTab, Widget>{
    AppTab.home: PrayerHomeScreen(),
    AppTab.quran: QuranScreen(),
    AppTab.explore: HubScreen(),
    AppTab.settings: SettingsScreen(),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
