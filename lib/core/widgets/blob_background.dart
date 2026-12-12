import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Organic backdrop of the main screens (docs/05_UI_UX_DESIGN.md §1.4): the
/// theme's base colour with four overlapping green blobs whose tints come
/// from [AppPalette.blobs].
///
/// Plain radial gradients, no `BackdropFilter`: it paints cheaply, and only
/// the glass cards above blur it. Place it as `Positioned.fill` in a `Stack`.
class BlobBackground extends StatelessWidget {
  const BlobBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final blobs = palette.blobs;
    return IgnorePointer(
      child: Stack(
        children: [
          Positioned.fill(child: ColoredBox(color: palette.backgroundBase)),
          Positioned(top: -70, left: -100, child: _Blob(blobs[0], size: 380)),
          Positioned(top: 170, right: -80, child: _Blob(blobs[1], size: 320)),
          Positioned(
            bottom: -130,
            left: -40,
            child: _Blob(blobs[2], size: 400),
          ),
          Positioned(bottom: 40, left: -90, child: _Blob(blobs[3], size: 280)),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob(this.tint, {required this.size});

  final BlobTint tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = tint.color;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: tint.opacity),
              color.withValues(alpha: tint.opacity * 0.35),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.55, 1.0],
          ),
        ),
      ),
    );
  }
}
