import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/user_theme_scope.dart';
import '../../l10n/app_localizations.dart';
import '../app_tab.dart';

/// Bottom navigation bar (docs/05_UI_UX_DESIGN.md §2): dark in both themes,
/// four icon-only destinations, each with a localized label for screen
/// readers and as a long-press tooltip.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.active, required this.onSelect});

  final AppTab active;
  final ValueChanged<AppTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = _userPalette(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.navBarBg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.navTop),
        ),
        boxShadow: AppColors.shadowNav,
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: AppSpacing.navBarHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final tab in AppTab.values)
                _NavItem(
                  tab: tab,
                  selected: tab == active,
                  onTap: () {
                    if (tab == active) return;
                    unawaited(HapticFeedback.selectionClick());
                    onSelect(tab);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = _userPalette(context);
    final label = tab.label(AppLocalizations.of(context));
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: AppSpacing.navItemWidth / 2,
          child: SizedBox(
            width: AppSpacing.navItemWidth,
            height: AppSpacing.navBarHeight,
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1 : 0.92,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppMotion.fast,
                curve: AppMotion.curve,
                child: Icon(
                  tab.icon,
                  size: AppIconSize.lg,
                  color: selected
                      ? palette.navIconActive
                      : palette.navIconInactive,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar sits above the screens' dark default but follows the user's
/// theme (ADR 0003).
AppPalette _userPalette(BuildContext context) =>
    UserThemeScope.of(context).extension<AppPalette>() ?? AppPalette.dark;
