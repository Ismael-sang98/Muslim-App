import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';

/// Pulsing green glow behind the dial while the phone faces the Qibla
/// (`glowQibla`, docs/05 §1.8). Fades in and out with [active]; static when
/// animations are off (A11Y-07).
class QiblaHalo extends StatefulWidget {
  const QiblaHalo({super.key, required this.active, required this.diameter});

  final bool active;
  final double diameter;

  @override
  State<QiblaHalo> createState() => _QiblaHaloState();
}

class _QiblaHaloState extends State<QiblaHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: AppMotion.ambient,
  );
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(QiblaHalo old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _sync();
  }

  /// Ticks only while visible and animated: no frame cost otherwise.
  void _sync() {
    if (widget.active && !_still) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = AppColors.glowQiblaStill;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: widget.active ? 1 : 0,
      duration: AppMotion.of(context, AppMotion.standard),
      curve: AppMotion.curve,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (_, _) => DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [AppColors.glowQibla(_pulse.value)],
          ),
          child: SizedBox.square(dimension: widget.diameter),
        ),
      ),
    );
  }
}
