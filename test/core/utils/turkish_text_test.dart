import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/turkish_text.dart';

void main() {
  group('normalizePlaceName (PRD §5.8)', () {
    test('İstanbul and ISTANBUL fold to istanbul', () {
      expect(normalizePlaceName('İstanbul'), 'istanbul');
      expect(normalizePlaceName('İSTANBUL'), 'istanbul');
    });

    test('Üsküdar and ÜSKÜDAR fold to uskudar', () {
      expect(normalizePlaceName('Üsküdar'), 'uskudar');
      expect(normalizePlaceName('ÜSKÜDAR'), 'uskudar');
    });

    test('drops « (Merkez) » and punctuation', () {
      expect(normalizePlaceName('MUŞ (Merkez)'), 'mus');
      expect(
        normalizePlaceName('Kahramanmaraş-Dulkadiroğlu'),
        'kahramanmarasdulkadiroglu',
      );
    });

    test('every Turkish letter is folded', () {
      expect(foldTurkish('ıİşŞğĞçÇöÖüÜâÂîÎûÛ'), 'iIsSgGcCoOuUaAiIuU');
    });
  });

  test('searchKey ignores case and Turkish diacritics', () {
    expect(searchKey('Şanlıurfa').contains(searchKey('SANLI')), isTrue);
    expect(searchKey('İzmir'), 'izmir');
  });
}
