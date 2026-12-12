import 'package:meta/meta.dart';

import '../../../core/utils/turkish_text.dart';

/// One of the 869 districts (ilçe). [id] is the Diyanet identifier sent to
/// the proxy (`districtId`).
@immutable
class District {
  const District({required this.id, required this.name});

  final String id;
  final String name;

  /// The province's chief town, named `"… (Merkez)"` (`centralDistrict`).
  bool get isCentral => searchKey(name).contains('merkez');

  @override
  bool operator ==(Object other) =>
      other is District && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// One of the 81 provinces (il), with its districts.
@immutable
class Province {
  const Province({
    required this.id,
    required this.name,
    required this.districts,
  });

  final String id;
  final String name;
  final List<District> districts;

  /// The `(Merkez)` district, or `null` for malformed data.
  District? get centralDistrict {
    for (final district in districts) {
      if (district.isCentral) return district;
    }
    return null;
  }

  bool contains(District district) => districts.contains(district);

  @override
  bool operator ==(Object other) => other is Province && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
