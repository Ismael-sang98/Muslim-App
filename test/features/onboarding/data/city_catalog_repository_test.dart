import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/onboarding/data/city_catalog_repository.dart';

void main() {
  final json = File('assets/villes_turquie.json').readAsStringSync();

  test('asset: 81 provinces, 869 districts, one (Merkez) each', () {
    final provinces = decodeCityCatalog(json);
    expect(provinces, hasLength(81));
    expect(provinces.expand((p) => p.districts), hasLength(869));
    for (final province in provinces) {
      expect(
        province.districts.where((d) => d.isCentral),
        hasLength(1),
        reason: province.name,
      );
    }
  });

  test('parsed once, then served from memory', () async {
    var reads = 0;
    final repository = CityCatalogRepository(() async {
      reads++;
      return json;
    });
    await repository.loadProvinces();
    await repository.loadProvinces();
    expect(reads, 1);
  });

  test('a failed read is retried', () async {
    var reads = 0;
    final repository = CityCatalogRepository(() async {
      if (reads++ == 0) throw StateError('asset');
      return json;
    });
    await expectLater(repository.loadProvinces(), throwsStateError);
    expect(await repository.loadProvinces(), hasLength(81));
  });
}
