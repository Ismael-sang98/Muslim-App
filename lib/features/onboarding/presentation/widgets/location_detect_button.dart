import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/app_exception.dart';
import '../../../../core/api/error_messages.dart';
import '../../../../core/log/app_log.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/city_detection.dart';
import '../../domain/district_match.dart';

/// Snackbar duration of the GPS errors (docs/01 M4 rule 5).
const Duration _errorDuration = Duration(seconds: 3);

/// « Utiliser ma position »: runs the GPS detection and reports failures in
/// a 3 s snackbar; a permanent denial opens the app settings.
class LocationDetectButton extends ConsumerStatefulWidget {
  const LocationDetectButton({super.key, required this.onDetected});

  final ValueChanged<DistrictMatch> onDetected;

  @override
  ConsumerState<LocationDetectButton> createState() =>
      _LocationDetectButtonState();
}

class _LocationDetectButtonState extends ConsumerState<LocationDetectButton> {
  bool _loading = false;

  Future<void> _detect() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final detection = ref.read(cityDetectionProvider);
    setState(() => _loading = true);
    DistrictMatch? match;
    String? failure;
    try {
      match = await detection.detect();
    } on AppException catch (error) {
      failure = errorMessage(l10n, error);
      if (error.code == AppErrorCode.locationPermissionDeniedForever) {
        await detection.openAppSettings();
      }
    } on Object catch (error) {
      AppLog.w('City detection failed', error: error, name: 'Onboarding');
      failure = l10n.locationError;
    }
    if (!mounted) return;
    setState(() => _loading = false);
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(failure), duration: _errorDuration),
      );
    }
    if (match != null) widget.onDetected(match);
  }

  @override
  Widget build(BuildContext context) {
    return SecondaryButton(
      label: AppLocalizations.of(context).useMyLocation,
      icon: Icons.my_location_rounded,
      loading: _loading,
      onPressed: _loading ? null : _detect,
    );
  }
}
