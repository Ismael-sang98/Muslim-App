import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';

/// Shows the child at [index] while keeping every child mounted, so each
/// keeps its state (scroll position, loaded data) across switches (DEF-10).
/// Switching cross-fades opacity; instant when animations are disabled.
class FadeIndexedStack extends StatelessWidget {
  const FadeIndexedStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.page;
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          _TabLayer(
            key: ValueKey(i),
            visible: i == index,
            duration: duration,
            child: children[i],
          ),
      ],
    );
  }
}

/// One mounted tab: hidden tabs are transparent, ignore input, are excluded
/// from semantics and have their tickers paused.
class _TabLayer extends StatelessWidget {
  const _TabLayer({
    super.key,
    required this.visible,
    required this.duration,
    required this.child,
  });

  final bool visible;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        // The fade must keep ticking while the tab hides: only the tab's
        // own content is paused.
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: duration,
          curve: AppMotion.curve,
          child: TickerMode(enabled: visible, child: child),
        ),
      ),
    );
  }
}
