import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';

/// Surah or verse number in a diamond (docs/05 §3 QuranHome).
///
/// With a [heroTag], the badge flies from the surah list into the reader's
/// header: the diamond is drawn at [_referenceSize] and scaled, so it stays
/// crisp at every size of the flight.
class SurahNumberBadge extends StatelessWidget {
  const SurahNumberBadge({
    super.key,
    required this.number,
    this.size = AppSpacing.space40,
    this.heroTag,
  });

  final int number;
  final double size;
  final Object? heroTag;

  static const double _referenceSize = AppSpacing.space40;

  /// Hero tag of a surah's badge, shared by the list and the reader.
  static String surahTag(int surahId) => 'surah-badge-$surahId';

  @override
  Widget build(BuildContext context) {
    final badge = SizedBox.square(
      dimension: size,
      child: FittedBox(child: _Diamond(number: number)),
    );
    final tag = heroTag;
    if (tag == null) return ExcludeSemantics(child: badge);
    return ExcludeSemantics(
      child: Hero(
        tag: tag,
        child: Material(type: MaterialType.transparency, child: badge),
      ),
    );
  }
}

class _Diamond extends StatelessWidget {
  const _Diamond({required this.number});

  final int number;

  static const double _fillAlpha = 0.12;
  static const double _rimAlpha = 0.5;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    const side = SurahNumberBadge._referenceSize / math.sqrt2;
    return SizedBox.square(
      dimension: SurahNumberBadge._referenceSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: side,
              height: side,
              decoration: BoxDecoration(
                color: palette.accentPositive.withValues(alpha: _fillAlpha),
                border: Border.all(
                  color: palette.accentPositive.withValues(alpha: _rimAlpha),
                ),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
            ),
          ),
          Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: AppTypography.label.copyWith(
              color: palette.accentPositive,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
