import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/city_catalog.dart';

/// The 81 provinces / 869 districts of `assets/villes_turquie.json`
/// (docs/02 §4.4), parsed once and kept in memory.
class CityCatalogRepository {
  CityCatalogRepository(this._readAsset);

  final Future<String> Function() _readAsset;
  Future<List<Province>>? _provinces;

  Future<List<Province>> loadProvinces() =>
      _provinces ??= _load().catchError((Object error) {
        _provinces = null; // a failed read can be retried
        throw error;
      });

  Future<List<Province>> _load() async => decodeCityCatalog(await _readAsset());
}

/// Parses the asset: `[{province_id, province_nom, districts:[{id, nom}]}]`.
List<Province> decodeCityCatalog(String json) => [
  for (final province in jsonDecode(json) as List<Object?>)
    if (province case {
      'province_id': final String id,
      'province_nom': final String name,
      'districts': final List<Object?> districts,
    })
      Province(
        id: id,
        name: name,
        districts: [
          for (final district in districts)
            if (district case {'id': final String id, 'nom': final String name})
              District(id: id, name: name),
        ],
      ),
];

final cityCatalogRepositoryProvider = Provider<CityCatalogRepository>(
  (_) => CityCatalogRepository(
    () => rootBundle.loadString('assets/villes_turquie.json'),
  ),
);
