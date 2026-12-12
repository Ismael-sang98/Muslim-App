import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/localized_names.dart';
import '../../application/qibla_notifier.dart';
import 'qibla_dial_painter.dart';
import 'qibla_halo.dart';

/// The compass: halo, dial turned by `−heading`, centre pivot.
///
/// Only the rotation follows the sensor; the dial itself is painted once
/// into its own layer and repaints when the alignment or the theme changes.
class QiblaCompass extends ConsumerWidget {
  const QiblaCompass({super.key, required this.bearing, required this.size});

  final double bearing;

  /// Dial diameter (see `qiblaDialSize`).
  final double size;

  static const List<String> _cardinals = [
    'N', 'E', 'S', 'W', 'NE', 'SE', 'SW', 'NW', //
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aligned = ref.watch(qiblaAlignedProvider);
    final palette = AppPalette.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          QiblaHalo(active: aligned, diameter: size),
          _Rotation(
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.square(size),
                painter: QiblaDialPainter(
                  bearing: bearing,
                  aligned: aligned,
                  style: QiblaDialStyle.of(palette),
                  labels: [
                    for (final key in _cardinals) compassLabel(lang, key),
                  ],
                ),
              ),
            ),
          ),
          _Pivot(color: aligned ? palette.accentPositive : palette.textMuted),
        ],
      ),
    );
  }
}

/// Turns [child] so that north on the dial matches north on Earth.
class _Rotation extends ConsumerWidget {
  const _Rotation({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heading = ref.watch(
      qiblaAlignmentProvider.select((a) => a?.heading ?? 0),
    );
    return Transform.rotate(angle: -heading * pi / 180, child: child);
  }
}

class _Pivot extends StatelessWidget {
  const _Pivot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const SizedBox.square(dimension: AppSpacing.space12),
    );
  }
}
