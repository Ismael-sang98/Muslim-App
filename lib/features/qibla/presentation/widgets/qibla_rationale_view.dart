import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/qibla_notifier.dart';

/// Why the location is needed, shown before the system dialog (ADR 0004 §7).
class QiblaRationaleView extends ConsumerWidget {
  const QiblaRationaleView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.space32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.explore_rounded,
                  size: AppIconSize.xl,
                  color: palette.accentPositive,
                ),
              ),
              const SizedBox(height: AppSpacing.space16),
              Text(
                l10n.qiblaDirection,
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(color: palette.textPrimary),
              ),
              const SizedBox(height: AppSpacing.space8),
              Text(
                l10n.qiblaPermissionRationale,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.space32),
              PrimaryButton(
                label: l10n.qiblaPermissionContinue,
                onPressed: ref.read(qiblaProvider.notifier).requestPermission,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
