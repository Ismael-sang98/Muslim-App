import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';

/// Accent play / pause disc of the Quran players; the play, pause and
/// loading glyphs cross-fade (instant when animations are off).
class AudioPlayDisc extends StatelessWidget {
  const AudioPlayDisc({
    super.key,
    required this.isPlaying,
    required this.isLoading,
    required this.iconColor,
    required this.tooltip,
    required this.onPressed,
    this.size = AppSpacing.minTouchTarget,
  });

  final bool isPlaying;
  final bool isLoading;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget glyph = isLoading
        ? SizedBox.square(
            key: const ValueKey('loading'),
            dimension: AppIconSize.sm,
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.space2,
              color: iconColor,
            ),
          )
        : Icon(
            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            key: ValueKey(isPlaying),
            color: iconColor,
          );
    return IconButton.filled(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.brandGreenLight,
        minimumSize: Size.square(size),
      ),
      icon: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.fast),
        transitionBuilder: (child, animation) =>
            AppMotion.fadeScaleTransition(animation: animation, child: child),
        child: glyph,
      ),
    );
  }
}
