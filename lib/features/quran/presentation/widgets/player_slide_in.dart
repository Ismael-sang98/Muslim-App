import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';

/// Rises a floating player from the bottom edge as it appears and lowers
/// it as it leaves (instant when animations are off). [player] is `null`
/// while no audio plays.
class PlayerSlideIn extends StatelessWidget {
  const PlayerSlideIn({super.key, required this.player});

  final Widget? player;

  static final Tween<Offset> _rise = Tween(
    begin: const Offset(0, 1),
    end: Offset.zero,
  );

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.of(context, AppMotion.standard),
    switchInCurve: AppMotion.curve,
    switchOutCurve: AppMotion.exitCurve,
    transitionBuilder: (child, animation) => SlideTransition(
      position: _rise.animate(animation),
      child: FadeTransition(opacity: animation, child: child),
    ),
    child: player ?? const SizedBox.shrink(),
  );
}
