import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';

/// Floating surface of the Quran players: deep-green frosted glass over the
/// list scrolling beneath, a faint top-lit gradient and a hairline rim, in
/// both themes (the navigation bar's colour).
class PlayerSurface extends StatelessWidget {
  const PlayerSurface({super.key, required this.child});

  final Widget child;

  static const double _topAlpha = 0.86;
  static const double _bottomAlpha = 0.97;
  static const double _shadeDepth = 0.18;
  static const double _rimAlpha = 0.1;
  static const double _rimWidth = 0.5;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final base = palette.navBarBg;
    final shade = Color.lerp(base, Colors.black, _shadeDepth)!;
    final shape = BorderRadius.circular(AppRadius.xl);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space12,
        0,
        AppSpacing.space12,
        AppSpacing.space12,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: palette.shadowCard,
        ),
        child: ClipRRect(
          borderRadius: shape,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: GlassCard.blurDefault,
              sigmaY: GlassCard.blurDefault,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: shape,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    base.withValues(alpha: _topAlpha),
                    shade.withValues(alpha: _bottomAlpha),
                  ],
                ),
                border: Border.all(
                  color: AppColors.white.withValues(alpha: _rimAlpha),
                  width: _rimWidth,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Square tile naming the surah in Arabic, the player's « artwork ».
class PlayerArtwork extends StatelessWidget {
  const PlayerArtwork({super.key, required this.arabicName, this.number});

  final String arabicName;
  final int? number;

  static const double size = AppSpacing.minTouchTarget;
  static const double _fillAlpha = 0.16;

  @override
  Widget build(BuildContext context) {
    final label = arabicName.isNotEmpty ? arabicName : '${number ?? ''}';
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(AppSpacing.space6),
        decoration: BoxDecoration(
          color: AppColors.brandGreenLight.withValues(alpha: _fillAlpha),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: FittedBox(
          child: Text(
            label,
            textDirection: TextDirection.rtl,
            style: AppTypography.arabicTitle.copyWith(
              color: AppColors.brandGreenLight,
            ),
          ),
        ),
      ),
    );
  }
}
