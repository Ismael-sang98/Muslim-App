import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';

/// Shimmering placeholder shaped like the content it replaces
/// (docs/05_UI_UX_DESIGN.md §2). Static when animations are disabled
/// (A11Y-07); announced once as "loading" to screen readers.
class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({
    super.key,
    required this.height,
    this.width = double.infinity,
    this.radius = AppRadius.xl,
  });

  /// [count] stacked blocks of [height], spaced like cards.
  static Widget list({
    required int count,
    required double height,
    double radius = AppRadius.xl,
  }) => _SkeletonList(count: count, height: height, radius: radius);

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).loading,
      child: _Shimmering(
        child: _Block(width: width, height: height, radius: radius),
      ),
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList({
    required this.count,
    required this.height,
    required this.radius,
  });

  final int count;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).loading,
      child: _Shimmering(
        child: Column(
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.cardGap),
              _Block(width: double.infinity, height: height, radius: radius),
            ],
          ],
        ),
      ),
    );
  }
}

class _Shimmering extends StatelessWidget {
  const _Shimmering({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: Shimmer.fromColors(
        baseColor: palette.glassFill,
        highlightColor: palette.skeletonHighlight,
        enabled: !MediaQuery.disableAnimationsOf(context),
        child: child,
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    required this.width,
    required this.height,
    required this.radius,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    // The shimmer paints over this mask: only its shape matters.
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
