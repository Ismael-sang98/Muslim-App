import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/onboarding/domain/district_match.dart';

import '../onboarding_fixtures.dart';

PlaceNames place({
  String? admin,
  String? subAdmin,
  String? locality,
  String? subLocality,
}) => (
  administrativeArea: admin,
  subAdministrativeArea: subAdmin,
  locality: locality,
  subLocality: subLocality,
);

void main() {
  group('matchDistrict (PRD §5.8)', () {
    test('İstanbul / Üsküdar ⇒ ÜSKÜDAR (exact)', () {
      expect(
        matchDistrict(place(admin: 'İstanbul', subAdmin: 'Üsküdar'), provinces),
        const DistrictMatch(istanbul, uskudar),
      );
    });

    test('province and district by containment (≥ 4 letters)', () {
      expect(
        matchDistrict(
          place(admin: 'İstanbul İli', locality: 'Kadıköy Merkezi'),
          provinces,
        ),
        const DistrictMatch(istanbul, kadikoy),
      );
    });

    test('later candidates are tried in order', () {
      expect(
        matchDistrict(
          place(admin: 'Muş', subAdmin: 'Unknown', subLocality: 'Bulanık'),
          provinces,
        ),
        const DistrictMatch(mus, bulanik),
      );
    });

    test('no district match ⇒ the province (Merkez) district', () {
      expect(
        matchDistrict(place(admin: 'Muş', locality: 'Yeni Mahalle'), provinces),
        const DistrictMatch(mus, musCentre),
      );
    });

    test('short names never match by containment', () {
      expect(matchDistrict(place(admin: 'Mu'), provinces), isNull);
    });

    test('unknown or missing province ⇒ null', () {
      expect(matchDistrict(place(admin: 'Bavaria'), provinces), isNull);
      expect(matchDistrict(place(), provinces), isNull);
    });
  });

  test('centralDistrict is the (Merkez) one', () {
    expect(mus.centralDistrict, musCentre);
    expect(istanbulCentre.isCentral, isTrue);
    expect(uskudar.isCentral, isFalse);
  });
}
