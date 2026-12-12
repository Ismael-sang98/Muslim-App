import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_codec.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';

void main() {
  group('HadithCodec.decode', () {
    test('reads name, hadiths and the first non-empty grade', () {
      final edition = HadithCodec.decode('eng-bukhari', {
        'metadata': {'name': 'Sahih al-Bukhari'},
        'hadiths': [
          {
            'hadithnumber': 1,
            'text': 'Hadith one',
            'grades': [
              {'name': 'A', 'grade': ' '},
              {'name': 'Al-Albani', 'grade': 'Sahih'},
            ],
          },
          {'hadithnumber': 2, 'text': 'Hadith two'},
        ],
      });
      expect(edition.id, 'eng-bukhari');
      expect(edition.collectionName, 'Sahih al-Bukhari');
      expect(edition.hadiths, const [
        Hadith(number: 1, text: 'Hadith one', grade: 'Sahih'),
        Hadith(number: 2, text: 'Hadith two'),
      ]);
    });

    test('HADITH_PARSE_ERROR: a non-integer hadithnumber is skipped', () {
      final edition = HadithCodec.decode('eng-muslim', {
        'hadiths': [
          {'hadithnumber': 1, 'text': 'kept'},
          {'hadithnumber': 2.5, 'text': 'decimal'},
          {'hadithnumber': '3', 'text': 'string'},
          {'hadithnumber': null, 'text': 'missing'},
          {'text': 'absent'},
          'not a map',
          {'hadithnumber': 4.0, 'text': 'integral double'},
        ],
      });
      expect(edition.hadiths.map((h) => h.number), [1, 4]);
    });

    test('strips HTML and collapses spaces', () {
      final edition = HadithCodec.decode('x', {
        'hadiths': [
          {'hadithnumber': 1, 'text': '  <b>Narrated</b>\n  Abu   Hurairah '},
        ],
      });
      expect(edition.hadiths.single.text, 'Narrated Abu Hurairah');
    });

    test('API sections: unnamed or open ranges dropped, sorted by first', () {
      final edition = HadithCodec.decode('eng-bukhari', {
        'metadata': {
          'name': 'Sahih al-Bukhari',
          'sections': {'0': '', '2': 'Belief', '1': 'Revelation'},
          'section_details': {
            '0': {'hadithnumber_first': null, 'hadithnumber_last': null},
            '1': {'hadithnumber_first': 1, 'hadithnumber_last': 7},
            '2': {'hadithnumber_first': 8, 'hadithnumber_last': 58},
          },
        },
        'hadiths': <Object?>[],
      });
      expect(edition.sections, const [
        HadithSection(number: 1, name: 'Revelation', first: 1, last: 7),
        HadithSection(number: 2, name: 'Belief', first: 8, last: 58),
      ]);
    });

    test('a payload that is not an edition throws FormatException', () {
      expect(
        () => HadithCodec.decode('x', 'text'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => HadithCodec.decode('x', {'metadata': <String, Object?>{}}),
        throwsA(isA<FormatException>()),
      );
    });
  });

  test('encode then decode gives the same edition (cache form)', () {
    const edition = HadithEdition(
      id: 'tur-bukhari',
      collectionName: 'Sahih-i Buhari',
      hadiths: [
        Hadith(number: 1, text: 'Bir', grade: 'Sahih'),
        Hadith(number: 2, text: 'İki'),
      ],
      sections: [HadithSection(number: 1, name: 'Vahiy', first: 1, last: 7)],
    );
    final decoded = HadithCodec.decode(
      'tur-bukhari',
      HadithCodec.encode(edition),
    );
    expect(decoded.collectionName, edition.collectionName);
    expect(decoded.hadiths, edition.hadiths);
    expect(decoded.sections, edition.sections);
  });
}
