import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/qibla_notifier.dart';
import '../../domain/qibla_status.dart';

/// A blocking Qibla state with its one way out (ERROR_CATALOG §2.3):
/// grant, open the settings, retry — none for a missing compass.
class QiblaErrorView extends ConsumerWidget {
  const QiblaErrorView({super.key, required this.status});

  final QiblaStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final qibla = ref.read(qiblaProvider.notifier);
    final (icon, message, action, onAction) = switch (status) {
      QiblaServiceDisabled() => (
        Icons.location_disabled_rounded,
        l10n.locationServiceOff,
        l10n.openSettings,
        qibla.openLocationSettings,
      ),
      QiblaPermissionDenied() => (
        Icons.location_off_rounded,
        l10n.locationPermissionNeeded,
        l10n.grantPermission,
        qibla.requestPermission,
      ),
      QiblaPermissionDeniedForever() => (
        Icons.location_off_rounded,
        l10n.locationOpenSettings,
        l10n.openSettings,
        qibla.openAppSettings,
      ),
      QiblaUnavailable() => (
        Icons.gps_off_rounded,
        l10n.qiblaLocationUnavailable,
        l10n.retry,
        qibla.retry,
      ),
      _ => (Icons.sensors_off_rounded, l10n.noMagnetometer, null, null),
    };
    return EmptyState(
      icon: icon,
      title: l10n.qiblaDirection,
      message: message,
      actionLabel: action,
      onAction: onAction,
    );
  }
}
