import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/qibla_notifier.dart';
import 'qibla_compass.dart';
import 'qibla_info_footer.dart';
import 'qibla_status_badge.dart';

/// Smallest and largest dial diameters (PRD M6.4).
const double qiblaDialMin = 180;
const double qiblaDialMax = 320;

/// Share of the available height the dial takes (PRD M6.4).
const double qiblaDialHeightShare = 0.45;

/// Dial diameter for [available]: 45 % of the height, never wider than the
/// screen less its margins, bounded to [qiblaDialMin, qiblaDialMax] — so a
/// landscape screen keeps a usable dial (PLAT-02).
double qiblaDialSize(Size available) {
  final byHeight = available.height * qiblaDialHeightShare;
  final byWidth = available.width - 2 * AppSpacing.screenMargin;
  return min(byHeight, byWidth).clamp(qiblaDialMin, qiblaDialMax);
}

/// Position known: badge, compass, bearing, footer. Vibrates once on
/// entering the alignment window (docs/05 §1.10).
class QiblaReadyView extends ConsumerWidget {
  const QiblaReadyView({
    super.key,
    required this.bearing,
    required this.approximate,
  });

  final double bearing;
  final bool approximate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref
      ..listen(qiblaAlignedProvider, (was, aligned) {
        if (aligned && was == false) {
          unawaited(HapticFeedback.mediumImpact());
        }
      })
      ..listen(qiblaHeadingProvider, (_, heading) {
        if (heading.hasError) ref.read(qiblaProvider.notifier).sensorFailed();
      });
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = qiblaDialSize(constraints.biggest);
        final gap = size * 0.1;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
            vertical: AppSpacing.space16,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: max(0, constraints.maxHeight - 2 * AppSpacing.space16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const QiblaStatusBadge(),
                SizedBox(height: gap),
                _DialWithLabel(bearing: bearing, size: size),
                SizedBox(height: gap),
                _Bearing(bearing: bearing),
                SizedBox(height: gap),
                QiblaInfoFooter(approximate: approximate),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The compass, read out as "Qibla bearing x degrees, status" (A11Y-03).
class _DialWithLabel extends ConsumerWidget {
  const _DialWithLabel({required this.bearing, required this.size});

  final double bearing;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final aligned = ref.watch(qiblaAlignedProvider);
    return Semantics(
      image: true,
      label: l10n.qiblaBearingSemantics(
        bearing.toStringAsFixed(1),
        aligned ? l10n.facingQibla : l10n.rotatePhone,
      ),
      child: ExcludeSemantics(
        child: QiblaCompass(bearing: bearing, size: size),
      ),
    );
  }
}

class _Bearing extends StatelessWidget {
  const _Bearing({required this.bearing});

  final double bearing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return ExcludeSemantics(
      child: Column(
        children: [
          Text(
            '${NumberFormat('0.0', locale).format(bearing)}°',
            style: AppTypography.title.copyWith(
              color: palette.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            l10n.kaabaDirection,
            style: AppTypography.overline.copyWith(
              color: palette.accentPositive,
            ),
          ),
        ],
      ),
    );
  }
}
