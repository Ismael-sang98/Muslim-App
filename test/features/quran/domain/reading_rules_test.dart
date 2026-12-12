import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/domain/reading_rules.dart';

void main() {
  group('translationFontSize (PRD §5.14)', () {
    test('24 ⇒ 15, 16 ⇒ 10, 40 ⇒ 22', () {
      expect(translationFontSize(24), 15);
      expect(translationFontSize(16), 10);
      expect(translationFontSize(40), 22);
    });

    test('is rounded and bounded for every reader size', () {
      for (var size = 16.0; size <= 40; size += 2) {
        final value = translationFontSize(size);
        expect(value, value.roundToDouble());
        expect(value, inInclusiveRange(10, 22));
      }
    });
  });

  group('ArabicFontSize (PRD M9.4)', () {
    test('steps by 2 within 16–40', () {
      expect(ArabicFontSize.increase(24), 26);
      expect(ArabicFontSize.decrease(24), 22);
      expect(ArabicFontSize.increase(40), 40);
      expect(ArabicFontSize.decrease(16), 16);
    });

    test('parses the stored value, defaulting to 24', () {
      expect(ArabicFontSize.parse('30.0'), 30);
      expect(ArabicFontSize.parse('90'), 40);
      expect(ArabicFontSize.parse(null), 24);
      expect(ArabicFontSize.parse('abc'), 24);
    });
  });

  group('parseVerseReference (PRD M9.3)', () {
    test('reads S:V with spaces', () {
      expect(parseVerseReference('2:255'), const VerseReference(2, 255));
      expect(parseVerseReference(' 2 : 255 '), const VerseReference(2, 255));
    });

    test('rejects out-of-range surahs, verse 0 and other text', () {
      expect(parseVerseReference('115:1'), isNull);
      expect(parseVerseReference('0:1'), isNull);
      expect(parseVerseReference('2:0'), isNull);
      expect(parseVerseReference('fatiha'), isNull);
      expect(parseVerseReference('2:2555'), isNull);
    });
  });

  test('search starts at 2 characters', () {
    expect(isQuranSearchActive('a'), isFalse);
    expect(isQuranSearchActive(' a '), isFalse);
    expect(isQuranSearchActive('al'), isTrue);
  });

  test('formatPlaybackTime reads m:ss, h:mm:ss from an hour', () {
    expect(formatPlaybackTime(Duration.zero), '0:00');
    expect(formatPlaybackTime(const Duration(seconds: 9)), '0:09');
    expect(formatPlaybackTime(const Duration(minutes: 2, seconds: 31)), '2:31');
    expect(formatPlaybackTime(const Duration(seconds: -3)), '0:00');
    expect(
      formatPlaybackTime(const Duration(hours: 2, minutes: 5, seconds: 7)),
      '2:05:07',
    );
  });
}
