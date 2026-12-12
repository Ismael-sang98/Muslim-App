import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_typography.dart';

/// Colours of the dial, taken from the theme so it reads in light and dark.
@immutable
class QiblaDialStyle {
  const QiblaDialStyle({
    required this.faceCenter,
    required this.faceEdge,
    required this.rim,
    required this.ink,
    required this.inkSecondary,
    required this.qibla,
  });

  factory QiblaDialStyle.of(AppPalette palette) => QiblaDialStyle(
    faceCenter: Color.alphaBlend(palette.glassFill, palette.backgroundBase),
    faceEdge: Color.alphaBlend(
      palette.glassFillEnd,
      palette.backgroundGradientBottom,
    ),
    rim: palette.glassBorder,
    ink: palette.textPrimary,
    inkSecondary: palette.textSecondary,
    qibla: palette.accentPositive,
  );

  final Color faceCenter;
  final Color faceEdge;
  final Color rim;
  final Color ink;
  final Color inkSecondary;
  final Color qibla;

  @override
  bool operator ==(Object other) =>
      other is QiblaDialStyle &&
      other.faceCenter == faceCenter &&
      other.faceEdge == faceEdge &&
      other.rim == rim &&
      other.ink == ink &&
      other.inkSecondary == inkSecondary &&
      other.qibla == qibla;

  @override
  int get hashCode =>
      Object.hash(faceCenter, faceEdge, rim, ink, inkSecondary, qibla);
}

/// The compass face, north up: ticks every 5°, localized cardinal letters,
/// the north needle and the Kaaba marker at [bearing]. The caller rotates it
/// by `−heading`, so it repaints only when the bearing, the alignment or the
/// theme changes.
class QiblaDialPainter extends CustomPainter {
  const QiblaDialPainter({
    required this.bearing,
    required this.aligned,
    required this.style,
    required this.labels,
  });

  final double bearing;
  final bool aligned;
  final QiblaDialStyle style;

  /// N, E, S, W, NE, SE, SW, NW in the reader's language.
  final List<String> labels;

  static const double _rimWidth = 1.5;
  static const double _tickInset = 3;
  static const double _cardinalRadius = 0.76;
  static const double _needleRadius = 0.4;
  static const double _needleHalfWidth = 9;
  static const double _markerRadius = 15;
  static const double _markerInset = 18;
  static const double _lineInset = 28;
  static const String _kaaba = '\u{1F54B}';

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    _face(canvas, center, radius);
    _ticks(canvas, center, radius);
    _cardinals(canvas, center, radius);
    _qiblaLine(canvas, center, radius);
    _needle(canvas, center, radius * _needleRadius);
    _marker(canvas, center, radius);
  }

  static Offset _polar(Offset center, double distance, double degrees) {
    final angle = (degrees - 90) * pi / 180;
    return center + Offset(cos(angle), sin(angle)) * distance;
  }

  void _face(Canvas canvas, Offset center, double radius) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas
      ..drawCircle(
        center,
        radius - _rimWidth,
        Paint()
          ..shader = RadialGradient(
            colors: [style.faceCenter, style.faceEdge],
          ).createShader(rect),
      )
      ..drawCircle(
        center,
        radius - _rimWidth,
        Paint()
          ..color = style.rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = _rimWidth,
      );
  }

  void _ticks(Canvas canvas, Offset center, double radius) {
    final paint = Paint()..strokeCap = StrokeCap.round;
    final outer = radius - _tickInset;
    for (var degrees = 0; degrees < 360; degrees += 5) {
      final major = degrees % 45 == 0;
      final mid = degrees % 15 == 0;
      final length = major ? 14.0 : (mid ? 9.0 : 5.0);
      paint
        ..strokeWidth = major ? 2 : 1.2
        ..color = style.ink.withValues(
          alpha: major ? 0.85 : (mid ? 0.5 : 0.22),
        );
      canvas.drawLine(
        _polar(center, outer - length, degrees.toDouble()),
        _polar(center, outer, degrees.toDouble()),
        paint,
      );
    }
  }

  void _cardinals(Canvas canvas, Offset center, double radius) {
    for (var i = 0; i < labels.length; i++) {
      final cardinal = i < 4;
      final color = i == 0
          ? AppColors.danger
          : (cardinal ? style.ink : style.inkSecondary);
      final painter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: switch (i) {
            0 => AppTypography.compassNorth,
            < 4 => AppTypography.compassCardinal,
            _ => AppTypography.compassIntercardinal,
          }.copyWith(color: color),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final degrees = cardinal ? i * 90.0 : 45.0 + (i - 4) * 90;
      final at = _polar(center, radius * _cardinalRadius, degrees);
      painter.paint(canvas, at - Offset(painter.width, painter.height) / 2);
    }
  }

  void _qiblaLine(Canvas canvas, Offset center, double radius) {
    final end = _polar(center, radius - _lineInset, bearing);
    final paint = Paint()..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        center,
        end,
        paint
          ..color = style.qibla.withValues(alpha: aligned ? 0.35 : 0.22)
          ..strokeWidth = 6,
      )
      ..drawLine(
        center,
        end,
        paint
          ..color = style.qibla
          ..strokeWidth = 2,
      );
  }

  void _needle(Canvas canvas, Offset center, double length) {
    final tip = center.translate(0, -length);
    final tail = center.translate(0, length);
    final left = center.translate(-_needleHalfWidth, 0);
    final right = center.translate(_needleHalfWidth, 0);
    Path half(Offset end) => Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(left.dx, left.dy)
      ..lineTo(right.dx, right.dy)
      ..close();
    canvas
      ..drawPath(half(tip), Paint()..color = AppColors.danger)
      ..drawPath(half(tail), Paint()..color = style.ink.withValues(alpha: 0.3));
  }

  void _marker(Canvas canvas, Offset center, double radius) {
    final at = _polar(center, radius - _markerInset, bearing);
    canvas
      ..drawCircle(
        at,
        _markerRadius,
        Paint()..color = style.qibla.withValues(alpha: aligned ? 0.35 : 0.2),
      )
      ..drawCircle(
        at,
        _markerRadius,
        Paint()
          ..color = style.qibla
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    final kaaba = TextPainter(
      text: const TextSpan(text: _kaaba, style: AppTypography.compassMarker),
      textDirection: TextDirection.ltr,
    )..layout();
    kaaba.paint(canvas, at - Offset(kaaba.width, kaaba.height) / 2);
  }

  @override
  bool shouldRepaint(QiblaDialPainter old) =>
      old.bearing != bearing ||
      old.aligned != aligned ||
      old.style != style ||
      !_sameLabels(old.labels, labels);

  static bool _sameLabels(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
