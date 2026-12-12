import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/qibla_rules.dart';

/// Below the dial: the approximate-position notice when the last known fix
/// is used (`LOCATION_APPROXIMATE`), then the Kaaba coordinates.
class QiblaInfoFooter extends StatelessWidget {
  const QiblaInfoFooter({super.key, required this.approximate});

  final bool approximate;

  /// Two decimals without rounding up: 39.8262 reads 39.82 (docs/05 §3).
  static String _truncated(double degrees) =>
      ((degrees * 100).truncate() / 100).toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final coordinates =
        '${_truncated(kaabaLatitude)}°N  ${_truncated(kaabaLongitude)}°E';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (approximate) ...[
          StatusBanner(message: l10n.qiblaLastKnownLocationWarning),
          const SizedBox(height: AppSpacing.space12),
        ],
        Text(
          '${l10n.kaabaMecca}  ·  $coordinates',
          textAlign: TextAlign.center,
          style: AppTypography.caption.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}
