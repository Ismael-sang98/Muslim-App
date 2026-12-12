import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_motion.dart';

/// Rows built during the first frame a collection appears fade and rise in
/// (staggered); rows built later — while scrolling — appear as they are.
class RevealWindow {
  bool _open = true;
  bool _closing = false;

  /// Whether rows built now should play their entrance.
  bool get isOpen => _open;

  /// Closes the window at the end of the current frame.
  void closeAfterFrame() {
    if (_closing) return;
    _closing = true;
    SchedulerBinding.instance.addPostFrameCallback((_) => _open = false);
  }
}

/// Fades [child] in from slightly below, [index] steps after the first row
/// (`AppMotion.stagger`); static when [enabled] is false or animations are
/// turned off (A11Y-07).
class EntranceReveal extends StatelessWidget {
  const EntranceReveal({
    super.key,
    required this.index,
    required this.enabled,
    required this.child,
  });

  final int index;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.entrance);
    if (!enabled || duration == Duration.zero) return child;
    return child
        .animate(delay: AppMotion.stagger(index))
        .fadeIn(duration: duration, curve: AppMotion.curve)
        .slideY(
          begin: AppMotion.entranceRise,
          end: 0,
          duration: duration,
          curve: AppMotion.curve,
        );
  }
}
