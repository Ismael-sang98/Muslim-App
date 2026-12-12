import 'package:meta/meta.dart';

/// State of the Qibla screen (docs/03_APPFLOW.md §2.4). Only [QiblaReady]
/// carries a bearing: a heading is never shown without a position.
@immutable
sealed class QiblaStatus {
  const QiblaStatus();

  /// States left automatically when the app comes back to the foreground
  /// (PRD M6.2): the user may have fixed them in the system settings.
  bool get retriesOnResume => false;
}

/// Checking the sensor, the location service, the permission and the fix.
final class QiblaLoading extends QiblaStatus {
  const QiblaLoading();
}

/// No compass on the device. Terminal (`COMPASS_NO_SENSOR`).
final class QiblaNoSensor extends QiblaStatus {
  const QiblaNoSensor();
}

/// Location service switched off (`LOCATION_SERVICE_OFF`).
final class QiblaServiceDisabled extends QiblaStatus {
  const QiblaServiceDisabled();

  @override
  bool get retriesOnResume => true;
}

/// Permission not granted yet: the explanation is shown before the system
/// dialog (ADR 0004 §7).
final class QiblaPermissionRationale extends QiblaStatus {
  const QiblaPermissionRationale();
}

/// Permission refused once (`LOCATION_PERMISSION_DENIED`).
final class QiblaPermissionDenied extends QiblaStatus {
  const QiblaPermissionDenied();

  @override
  bool get retriesOnResume => true;
}

/// Permission refused for good (`LOCATION_PERMISSION_DENIED_FOREVER`).
final class QiblaPermissionDeniedForever extends QiblaStatus {
  const QiblaPermissionDeniedForever();

  @override
  bool get retriesOnResume => true;
}

/// No fix in time and no last known position (`LOCATION_UNAVAILABLE`).
final class QiblaUnavailable extends QiblaStatus {
  const QiblaUnavailable();

  @override
  bool get retriesOnResume => true;
}

/// Position known: [bearing] in degrees from true north; [approximate] when
/// it comes from the last known position (`LOCATION_APPROXIMATE`).
final class QiblaReady extends QiblaStatus {
  const QiblaReady({required this.bearing, this.approximate = false});

  final double bearing;
  final bool approximate;

  @override
  bool operator ==(Object other) =>
      other is QiblaReady &&
      other.bearing == bearing &&
      other.approximate == approximate;

  @override
  int get hashCode => Object.hash(bearing, approximate);
}
