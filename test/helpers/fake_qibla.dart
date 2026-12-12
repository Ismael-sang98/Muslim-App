import 'dart:async';

import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/location/location_repository.dart';
import 'package:namaz_vakti/features/onboarding/domain/district_match.dart';
import 'package:namaz_vakti/features/qibla/data/compass_repository.dart';

/// Scripted device location: no plugin, no GPS.
class FakeLocationRepository implements LocationRepository {
  FakeLocationRepository({
    this.serviceOn = true,
    this.accessNow = LocationAccess.granted,
    this.accessAfterRequest = LocationAccess.granted,
    this.fix = (latitude: 41.0082, longitude: 28.9784),
    this.lastFix,
  });

  bool serviceOn;
  LocationAccess accessNow;
  LocationAccess accessAfterRequest;

  /// `null`: the fresh fix times out (`LOCATION_UNAVAILABLE`).
  GeoPosition? fix;
  GeoPosition? lastFix;
  int requests = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;

  @override
  Future<bool> isServiceEnabled() async => serviceOn;

  @override
  Future<LocationAccess> access() async => accessNow;

  @override
  Future<LocationAccess> requestAccess() async {
    requests++;
    return accessNow = accessAfterRequest;
  }

  @override
  Future<GeoPosition> currentPosition({
    Duration timeLimit = const Duration(seconds: 15),
  }) async {
    final position = fix;
    if (position == null) {
      throw const DeviceException(AppErrorCode.locationUnavailable);
    }
    return position;
  }

  @override
  Future<GeoPosition?> lastKnown() async => lastFix;

  @override
  Future<PlaceNames?> reverseGeocode(GeoPosition position) async => null;

  @override
  Future<void> openAppSettings() async => appSettingsOpened++;

  @override
  Future<void> openLocationSettings() async => locationSettingsOpened++;
}

/// A compass driven by the test.
class FakeCompass implements CompassRepository {
  FakeCompass({this.hasSensor = true});

  @override
  bool hasSensor;

  final StreamController<double> controller =
      StreamController<double>.broadcast();

  @override
  Stream<double>? headings() => hasSensor ? controller.stream : null;

  Future<void> close() => controller.close();
}
