import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/app_update/data/app_update_repository.dart';
import 'package:namaz_vakti/features/app_update/domain/app_release.dart';

void main() {
  group('isNewerVersion (PRD §5.7)', () {
    test('v2.8.0 vs 2.7.2 ⇒ true', () {
      expect(isNewerVersion('v2.8.0', '2.7.2'), isTrue);
    });
    test('v2.7.2 vs 2.7.2 ⇒ false', () {
      expect(isNewerVersion('v2.7.2', '2.7.2'), isFalse);
    });
    test('v2.7.3-beta ⇒ 2.7.0 ⇒ false (known limit)', () {
      expect(isNewerVersion('v2.7.3-beta', '2.7.2'), isFalse);
    });
    test('the local +build suffix is ignored', () {
      expect(isNewerVersion('2.7.3', '2.7.2+15'), isTrue);
      expect(isNewerVersion('2.7.2', '2.7.2+15'), isFalse);
    });
    test('missing parts count as 0; older is never newer', () {
      expect(isNewerVersion('v3', '2.9.9'), isTrue);
      expect(isNewerVersion('v2.6.9', '2.7.0'), isFalse);
    });
  });

  group('decodeRelease', () {
    test('the first .apk asset wins over the page', () {
      final release = decodeRelease({
        'tag_name': 'v2.8.0',
        'html_url': 'https://github.com/x/releases/v2.8.0',
        'assets': [
          {'name': 'notes.txt', 'browser_download_url': 'https://a/notes'},
          {'name': 'app.apk', 'browser_download_url': 'https://a/app.apk'},
        ],
      });
      expect(release?.version, '2.8.0');
      expect(release?.downloadUrl, 'https://a/app.apk');
    });

    test('no apk ⇒ the release page', () {
      final release = decodeRelease({
        'tag_name': 'v2.8.0',
        'html_url': 'https://github.com/x/releases/v2.8.0',
      });
      expect(release?.downloadUrl, 'https://github.com/x/releases/v2.8.0');
    });

    test('unusable payloads ⇒ null', () {
      expect(decodeRelease(null), isNull);
      expect(decodeRelease({'tag_name': ''}), isNull);
      expect(decodeRelease(['v2']), isNull);
    });
  });
}
