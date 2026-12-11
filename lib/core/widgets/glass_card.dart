import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';

/// Frosted-glass surface (docs/05_UI_UX_DESIGN.md §2): real backdrop blur, a
/// fill and rim taken from [AppPalette], and the `shadowCard` elevation.
///
/// Meant for fixed cards, never for scrolling backgrounds: each instance is a
/// separate GPU pass.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.radius = AppRadius.xl,
    this.blur = blurDefault,
    this.padding,
    this.borderColor,
    this.fillOpacity,
    this.shadow,
  });

  /// `glassBlurDefault` (§1.8).
  static const double blurDefault = 18;

  /// `glassBlurSubtle` (§1.8), e.g. the prayer list.
  static const double blurSubtle = 10;

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry? padding;

  /// Rim colour; defaults to the palette's `glassBorder`.
  final Color? borderColor;

  /// White fill opacity override, kept for screens not migrated yet
  /// (ADR 0003); `null` uses the palette's glass fill.
  final double? fillOpacity;

  /// Elevation override; defaults to the palette's `shadowCard`.
  final List<BoxShadow>? shadow;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final opacity = fillOpacity;
    final fill = opacity == null
        ? [palette.glassFill, palette.glassFillEnd]
        : [
            AppColors.white.withValues(alpha: opacity),
            AppColors.white.withValues(alpha: opacity * 0.6),
          ];
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: shadow ?? palette.shadowCard,
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: fill,
              ),
              border: Border.all(color: borderColor ?? palette.glassBorder),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
