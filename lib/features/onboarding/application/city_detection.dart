import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/app_exception.dart';
import '../../../core/location/location_repository.dart';
import '../data/city_catalog_repository.dart';
import '../domain/district_match.dart';

/// GPS detection of the district (docs/01 M4 rule 5, §5.8). Throws a
/// [DeviceException]: location codes, or `CITY_NOT_DETECTED` when no
/// province matches.
class CityDetection {
  const CityDetection(this._location, this._catalog);

  final LocationRepository _location;
  final CityCatalogRepository _catalog;

  Future<DistrictMatch> detect() async {
    final provinces = await _catalog.loadProvinces();
    final position = await _location.currentPosition();
    final place = await _location.reverseGeocode(position);
    final match = place == null ? null : matchDistrict(place, provinces);
    if (match == null) {
      throw const DeviceException(AppErrorCode.cityNotDetected);
    }
    return match;
  }

  /// Sends the user to the system settings (permanent denial).
  Future<void> openAppSettings() => _location.openAppSettings();
}

final cityDetectionProvider = Provider<CityDetection>(
  (ref) => CityDetection(
    ref.watch(locationRepositoryProvider),
    ref.watch(cityCatalogRepositoryProvider),
  ),
);
