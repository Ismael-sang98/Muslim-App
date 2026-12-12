import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../features/onboarding/domain/district_match.dart';
import '../api/app_exception.dart';

/// A device position. Never logged (AGENTS.md §2: no GPS coordinates).
typedef GeoPosition = ({double latitude, double longitude});

/// Location permission, without the plugin's type.
enum LocationAccess {
  granted,

  /// Not granted; asking again shows the system dialog.
  denied,

  /// Refused for good; only the app settings can grant it.
  deniedForever,
}

/// geolocator + geocoding behind [DeviceException] codes (docs/02 §4.4,
/// ERROR_CATALOG §2.3).
class LocationRepository {
  const LocationRepository();

  /// Asks for the permission first (so that the dialog shows even with the
  /// service off), then checks the service and reads a medium-accuracy fix.
  Future<GeoPosition> currentPosition({
    Duration timeLimit = const Duration(seconds: 15),
  }) async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const DeviceException(AppErrorCode.locationPermissionDeniedForever);
    }
    if (permission == LocationPermission.denied) {
      throw const DeviceException(AppErrorCode.locationPermissionDenied);
    }
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const DeviceException(AppErrorCode.locationServiceOff);
    }
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: timeLimit,
        ),
      );
      return (latitude: position.latitude, longitude: position.longitude);
    } on Exception catch (error) {
      throw DeviceException(AppErrorCode.locationUnavailable, cause: error);
    }
  }

  /// Whether the device location service is on.
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  /// The current permission, without asking.
  Future<LocationAccess> access() async =>
      _accessOf(await Geolocator.checkPermission());

  /// Shows the system dialog when the permission can still be asked.
  Future<LocationAccess> requestAccess() async =>
      _accessOf(await Geolocator.requestPermission());

  static LocationAccess _accessOf(LocationPermission permission) =>
      switch (permission) {
        LocationPermission.always ||
        LocationPermission.whileInUse => LocationAccess.granted,
        LocationPermission.deniedForever => LocationAccess.deniedForever,
        LocationPermission.denied ||
        LocationPermission.unableToDetermine => LocationAccess.denied,
      };

  /// The last known fix, or `null`.
  Future<GeoPosition?> lastKnown() async {
    final position = await Geolocator.getLastKnownPosition();
    if (position == null) return null;
    return (latitude: position.latitude, longitude: position.longitude);
  }

  /// Names of [position], or `null` when the geocoder finds nothing.
  Future<PlaceNames?> reverseGeocode(GeoPosition position) async {
    final List<Placemark> marks;
    try {
      marks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
    } on Exception catch (error) {
      throw DeviceException(AppErrorCode.cityNotDetected, cause: error);
    }
    if (marks.isEmpty) return null;
    final mark = marks.first;
    return (
      administrativeArea: mark.administrativeArea,
      subAdministrativeArea: mark.subAdministrativeArea,
      locality: mark.locality,
      subLocality: mark.subLocality,
    );
  }

  /// Opens the app's system settings (permission permanently denied).
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  /// Opens the system location settings (service switched off).
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();
}

final locationRepositoryProvider = Provider<LocationRepository>(
  (_) => const LocationRepository(),
);
