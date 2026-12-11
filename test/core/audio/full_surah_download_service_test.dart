import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/audio/full_surah_download_service.dart';

void main() {
  group('Quran audio download validation', () {
    test('accepts ID3 and MPEG frame headers but rejects an HTML response', () {
      expect(hasMp3Signature([0x49, 0x44, 0x33, 0x04, 0x00]), isTrue);
      expect(hasMp3Signature([0x00, 0xff, 0xfb, 0x90, 0x64]), isTrue);
      expect(hasMp3Signature('<html>error</html>'.codeUnits), isFalse);
    });
  });
}
