import 'package:meta/meta.dart';

import '../../../core/utils/turkish_text.dart';
import 'city_catalog.dart';

/// Names of a reverse-geocoded position (from the most to the least
/// precise for the district).
typedef PlaceNames = ({
  String? administrativeArea,
  String? subAdministrativeArea,
  String? locality,
  String? subLocality,
});

/// Result of [matchDistrict]. [district] is `null` when only the province
/// was recognised: the user then picks the district.
@immutable
class DistrictMatch {
  const DistrictMatch(this.province, this.district);

  final Province province;
  final District? district;

  @override
  bool operator ==(Object other) =>
      other is DistrictMatch &&
      other.province == province &&
      other.district == district;

  @override
  int get hashCode => Object.hash(province, district);
}

/// Shortest normalised name allowed to match by containment.
const int _minContainment = 4;

/// docs/01 §5.8: province by exact then containment match of
/// `administrativeArea`; district by exact then containment match of
/// `subAdministrativeArea`, `locality`, `subLocality`; otherwise the
/// province's `(Merkez)` district. `null` when no province matches.
DistrictMatch? matchDistrict(PlaceNames place, List<Province> provinces) {
  final province = _bestMatch(
    normalizePlaceName(place.administrativeArea ?? ''),
    provinces,
    (p) => p.name,
  );
  if (province == null) return null;
  for (final candidate in [
    place.subAdministrativeArea,
    place.locality,
    place.subLocality,
  ]) {
    final district = _bestMatch(
      normalizePlaceName(candidate ?? ''),
      province.districts,
      (d) => d.name,
    );
    if (district != null) return DistrictMatch(province, district);
  }
  return DistrictMatch(province, province.centralDistrict);
}

T? _bestMatch<T>(String target, List<T> options, String Function(T) nameOf) {
  if (target.isEmpty) return null;
  for (final option in options) {
    if (normalizePlaceName(nameOf(option)) == target) return option;
  }
  if (target.length < _minContainment) return null;
  for (final option in options) {
    final name = normalizePlaceName(nameOf(option));
    if (name.length < _minContainment) continue;
    if (name.contains(target) || target.contains(name)) return option;
  }
  return null;
}
