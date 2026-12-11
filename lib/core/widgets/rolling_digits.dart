import 'package:flutter/material.dart';

import '../theme/app_motion.dart';

/// Text whose characters roll in from below when they change, like an
/// odometer: only the digits that changed move. Expects tabular figures so
/// the width never shifts. Instant when animations are disabled.
class RollingDigits extends StatelessWidget {
  const RollingDigits(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  static const Offset _from = Offset(0, 0.45);

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.standard);
    // Characters cannot wrap: shrink rather than overflow at large text
    // scales or on narrow screens (A11Y-04).
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, char) in text.characters.indexed)
            AnimatedSwitcher(
              duration: duration,
              switchInCurve: AppMotion.curve,
              switchOutCurve: AppMotion.exitCurve,
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.center,
                children: [...previous, ?current],
              ),
              transitionBuilder: (child, animation) {
                final entering = child.key == ValueKey('$index$char');
                final offset = Tween<Offset>(
                  begin: entering ? _from : -_from,
                  end: Offset.zero,
                ).animate(animation);
                return ClipRect(
                  child: SlideTransition(
                    position: offset,
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                );
              },
              child: Text(char, key: ValueKey('$index$char'), style: style),
            ),
        ],
      ),
    );
  }
}
