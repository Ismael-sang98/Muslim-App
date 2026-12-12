import 'package:namaz_vakti/features/onboarding/domain/city_catalog.dart';

const District uskudar = District(id: '9541', name: 'ÜSKÜDAR');
const District istanbulCentre = District(id: '9540', name: 'İSTANBUL (Merkez)');
const District kadikoy = District(id: '9542', name: 'KADIKÖY');
const District musCentre = District(id: '9822', name: 'MUŞ (Merkez)');
const District bulanik = District(id: '9823', name: 'BULANIK');

const Province istanbul = Province(
  id: '539',
  name: 'İSTANBUL',
  districts: [istanbulCentre, kadikoy, uskudar],
);
const Province mus = Province(
  id: '548',
  name: 'MUŞ',
  districts: [bulanik, musCentre],
);

const List<Province> provinces = [istanbul, mus];
