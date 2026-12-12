import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/config/quran_translation_id.dart';
import 'package:namaz_vakti/features/quran/domain/verse.dart';

void main() {
  const translations = [
    VerseTranslation(resourceId: QuranTranslationId.tr, text: 'Hamd'),
    VerseTranslation(resourceId: QuranTranslationId.fr, text: 'Louange'),
    VerseTranslation(resourceId: QuranTranslationId.en, text: 'Praise'),
  ];

  group('translationText', () {
    test('matches the language resource id', () {
      expect(translationText(translations, 'tr'), 'Hamd');
      expect(translationText(translations, 'fr'), 'Louange');
      expect(translationText(translations, 'en'), 'Praise');
    });

    test('falls back to the request order, then the first text', () {
      const unnamed = [
        VerseTranslation(text: 'tr'),
        VerseTranslation(text: 'fr'),
      ];
      expect(translationText(unnamed, 'fr'), 'fr');
      expect(translationText(unnamed, 'en'), 'tr');
      expect(translationText(const [], 'fr'), '');
    });

    test('removes footnotes with their content (ADR 0004)', () {
      const noted = [
        VerseTranslation(
          resourceId: QuranTranslationId.en,
          text:
              'Guidance<sup foot_note=77>1</sup> for the righteous<sup>2</sup>.',
        ),
      ];
      expect(translationText(noted, 'en'), 'Guidance for the righteous.');
    });
  });

  test('cleanTranslation drops tags, decodes entities, tidies spaces', () {
    expect(
      cleanTranslation('<i>Say</i>, &quot;He is Allah&quot; &amp; One  .'),
      'Say, "He is Allah" & One.',
    );
  });

  test('a verse knows its surah', () {
    const verse = Verse(verseKey: '2:255', verseNumber: 255, arabic: 'ا');
    expect(verse.surahId, 2);
  });
}
