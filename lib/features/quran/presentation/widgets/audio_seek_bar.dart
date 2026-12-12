import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/reading_rules.dart';

/// Slim seek track of the Quran players (4 dp track, 6 dp thumb) on the
/// deep-green player surface. With [showTimes], elapsed and total time sit
/// under its ends in tabular figures, following the thumb while dragging.
class AudioSeekBar extends StatefulWidget {
  const AudioSeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.showTimes = false,
  });

  final Duration position;
  final Duration? duration;
  final ValueChanged<Duration> onSeek;
  final bool showTimes;

  @override
  State<AudioSeekBar> createState() => _AudioSeekBarState();
}

class _AudioSeekBarState extends State<AudioSeekBar> {
  double? _dragMilliseconds;

  static const Color _foreground = AppColors.white;
  static const Color _accent = AppColors.brandGreenLight;
  static const double _trackAlpha = 0.2;
  static const double _timeAlpha = 0.72;
  static const double _trackHeight = 3;
  static const double _restThumb = AppSpacing.space4;
  static const double _dragThumb = AppSpacing.space8;

  @override
  Widget build(BuildContext context) {
    final total = (widget.duration?.inMilliseconds ?? 0).toDouble();
    final max = total > 0 ? total : 1.0;
    final current =
        (_dragMilliseconds ?? widget.position.inMilliseconds.toDouble()).clamp(
          0.0,
          max,
        );
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: _trackHeight,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.space24,
          AppSpacing.space12,
          AppSpacing.space24,
          widget.showTimes ? AppSpacing.space8 : AppSpacing.space16,
        ),
        activeTrackColor: _accent,
        inactiveTrackColor: _foreground.withValues(alpha: _trackAlpha),
        thumbColor: _accent,
        // The thumb stays discreet until it is held.
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: _dragMilliseconds == null
              ? _restThumb
              : _dragThumb,
          elevation: 0,
          pressedElevation: 0,
        ),
        overlayColor: _accent.withValues(alpha: _trackAlpha),
        overlayShape: const RoundSliderOverlayShape(
          overlayRadius: AppSpacing.space16,
        ),
      ),
      child: Slider(
        max: max,
        value: current,
        onChanged: total <= 0
            ? null
            : (value) => setState(() => _dragMilliseconds = value),
        onChangeEnd: total <= 0
            ? null
            : (value) {
                setState(() => _dragMilliseconds = null);
                widget.onSeek(Duration(milliseconds: value.round()));
              },
      ),
    );
    if (!widget.showTimes) return slider;
    final style = AppTypography.caption.copyWith(
      color: _foreground.withValues(alpha: _timeAlpha),
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        slider,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatPlaybackTime(Duration(milliseconds: current.round())),
                style: style,
              ),
              Text(
                total > 0
                    ? formatPlaybackTime(Duration(milliseconds: total.round()))
                    : '–:––',
                style: style,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
