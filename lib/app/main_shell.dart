import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_motion.dart';
import '../features/home/home_screen.dart';
import '../features/hub/hub_screen.dart';
import '../features/quran/quran_provider.dart';
import '../features/quran/quran_screen.dart';
import '../features/settings/settings_screen.dart';
import 'widgets/app_bottom_nav.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  static const _screens = [
    HomeScreen(),
    QuranScreen(),
    HubScreen(),
    SettingsScreen(),
  ];

  static const _icons = [
    Icons.home_rounded,
    Icons.auto_stories,
    Icons.menu_open,
    Icons.settings_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(activeTabProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: AnimatedSwitcher(
        duration: AppMotion.page,
        reverseDuration: AppMotion.page,
        switchInCurve: AppMotion.curve,
        switchOutCurve: AppMotion.exitCurve,
        transitionBuilder: (child, animation) =>
            AppMotion.fadeScaleTransition(animation: animation, child: child),
        child: IndexedStack(
          key: ValueKey(currentIndex),
          index: currentIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: currentIndex,
        icons: _icons,
        onTap: (i) => ref.read(activeTabProvider.notifier).state = i,
      ),
    );
  }
}
