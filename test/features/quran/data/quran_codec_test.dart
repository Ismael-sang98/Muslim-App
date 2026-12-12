import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/data/quran_codec.dart';
import 'package:namaz_vakti/features/quran/domain/surah.dart';

import '../../../helpers/fake_quran.dart';

void main() {
  group('chapters validation (PRD §5.10)', () {
    test('accepts exactly 114 unique, complete chapters', () {
      expect(QuranCodec.isValidChapters(chaptersJson()), isTrue);
    });

    test('rejects a missing, duplicated or incomplete chapter', () {
      final missing = chaptersJson()..removeLast();
      final duplicated = chaptersJson()..[113] = chaptersJson().first;
      final short = chaptersJson()..[5]['verses_count'] = 2;
      final unnamed = chaptersJson()..[0]['name_arabic'] = ' ';
      for (final invalid in [missing, duplicated, short, unnamed]) {
        expect(QuranCodec.isValidChapters(invalid), isFalse);
      }
    });
  });

  group('verses validation (PRD §5.10)', () {
    test('accepts complete ordered verses', () {
      expect(
        QuranCodec.isValidVerses(surahJson(1, 7), 1, expectedCount: 7),
        isTrue,
      );
    });

    test('rejects partial, unordered or under-translated verses', () {
      final partial = surahJson(1, 6);
      final unordered = surahJson(1, 3).reversed.toList();
      final untranslated = surahJson(1, 3)
        ..[1]['translations'] = [
          {'text': 'only one'},
        ];
      expect(QuranCodec.isValidVerses(partial, 1, expectedCount: 7), isFalse);
      expect(QuranCodec.isValidVerses(unordered, 1), isFalse);
      expect(QuranCodec.isValidVerses(untranslated, 1), isFalse);
      expect(QuranCodec.isValidVerses(const [], 1), isFalse);
    });
  });

  test('daily verse needs a key, Arabic and a translation', () {
    expect(QuranCodec.isValidDailyVerse(verseJson(2, 255)), isTrue);
    expect(
      QuranCodec.isValidDailyVerse(verseJson(2, 255)..['verse_key'] = '2-255'),
      isFalse,
    );
    expect(
      QuranCodec.isValidDailyVerse(
        verseJson(2, 255)..['translations'] = <Object?>[],
      ),
      isFalse,
    );
  });

  test('maps chapters and verses to entities', () {
    final surah = QuranCodec.surah(chaptersJson()[1]);
    expect(surah.id, 2);
    expect(surah.translatedName, 'Meaning 2');
    expect(surah.meaningLanguage, 'en');
    final turkish = QuranCodec.surah({
      ...chaptersJson()[1],
      'translated_name': {'language_name': 'turkish', 'name': 'İnek'},
    });
    expect(turkish.meaningIn('tr'), 'İnek');
    expect(surah.revelationPlace, RevelationPlace.madinah);
    final verse = QuranCodec.verse(verseJson(2, 255))!;
    expect(verse.verseKey, '2:255');
    expect(verse.translationIn('fr'), 'fr 2:255');
  });

  test(
    'a /search result takes its Arabic from text and its number from the key',
    () {
      final verse = QuranCodec.verse({
        'verse_key': '3:7',
        'text': 'هُوَ <em>ٱلَّذِىٓ</em>',
        'translations': [
          {'resource_id': 20, 'text': 'It is <em>He</em>'},
        ],
      })!;
      expect(verse.verseNumber, 7);
      expect(verse.arabic, 'هُوَ ٱلَّذِىٓ');
      expect(verse.translationIn('en'), 'It is He');
    },
  );

  test('corrupted JSON decodes to null', () {
    expect(QuranCodec.decodeList('{broken'), isNull);
    expect(QuranCodec.decodeMap('[1, 2]'), isNull);
  });
}
