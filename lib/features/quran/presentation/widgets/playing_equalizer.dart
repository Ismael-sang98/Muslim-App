import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';

/// Three bars breathing at offset phases while a recitation plays; low and
/// still when paused, and still when animations are off (A11Y-07).
class PlayingEqualizer extends StatefulWidget {
  const PlayingEqualizer({
    super.key,
    required this.playing,
    required this.color,
  });

  final bool playing;
  final Color color;

  @override
  State<PlayingEqualizer> createState() => _PlayingEqualizerState();
}

class _PlayingEqualizerState extends State<PlayingEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: AppMotion.ambient,
  );

  static const double _height = AppIconSize.xs - AppSpacing.space2;
  static const double _barWidth = AppSpacing.space2 + 1;
  static const double _gap = AppSpacing.space2;
  static const double _rest = 0.3;
  static const List<double> _phases = [0, 0.33, 0.66];
  static const List<double> _speeds = [2, 3, 2.5];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PlayingEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final animate = widget.playing && !MediaQuery.disableAnimationsOf(context);
    if (animate && !_wave.isAnimating) {
      _wave.repeat();
    } else if (!animate && _wave.isAnimating) {
      _wave.stop();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  double _level(int bar) {
    if (!_wave.isAnimating) return widget.playing ? 0.6 : _rest;
    final angle = 2 * math.pi * (_wave.value * _speeds[bar] + _phases[bar]);
    return _rest + (1 - _rest) * (0.5 + 0.5 * math.sin(angle));
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: _height,
      child: AnimatedBuilder(
        animation: _wave,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var bar = 0; bar < _phases.length; bar++) ...[
              if (bar > 0) const SizedBox(width: _gap),
              Container(
                width: _barWidth,
                height: _height * _level(bar),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
