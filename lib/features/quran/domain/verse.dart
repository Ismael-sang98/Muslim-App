import '../../../core/config/quran_translation_id.dart';

/// One translation of a verse (quran.com `translations[]`).
class VerseTranslation {
  const VerseTranslation({required this.text, this.resourceId});

  /// quran.com resource id ([QuranTranslationId]); `null` when unknown.
  final int? resourceId;

  /// Raw text, possibly carrying HTML footnote markup.
  final String text;

  @override
  bool operator ==(Object other) =>
      other is VerseTranslation &&
      other.resourceId == resourceId &&
      other.text == text;

  @override
  int get hashCode => Object.hash(resourceId, text);
}

/// A verse (GLOSSARY `Verse`), identified by `verseKey = "{surahId}:{n}"`.
class Verse {
  const Verse({
    required this.verseKey,
    required this.verseNumber,
    required this.arabic,
    this.translations = const [],
  });

  final String verseKey;
  final int verseNumber;

  /// Uthmani Arabic text.
  final String arabic;
  final List<VerseTranslation> translations;

  int get surahId => int.tryParse(verseKey.split(':').first) ?? 0;

  /// Clean translation in [lang] (see [translationText]).
  String translationIn(String lang) => translationText(translations, lang);

  @override
  bool operator ==(Object other) =>
      other is Verse &&
      other.verseKey == verseKey &&
      other.verseNumber == verseNumber &&
      other.arabic == arabic &&
      _sameTranslations(other.translations, translations);

  @override
  int get hashCode =>
      Object.hash(verseKey, verseNumber, arabic, Object.hashAll(translations));

  static bool _sameTranslations(
    List<VerseTranslation> a,
    List<VerseTranslation> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Translation of [translations] in [lang], cleaned for display.
///
/// Matches the language's resource id first, then the position the app
/// requests them in (tr, fr, en), then the first non-empty text. Footnote
/// markers (`<sup>…</sup>`) are removed with their content (ADR 0004).
String translationText(List<VerseTranslation> translations, String lang) {
  final targetId = QuranTranslationId.forLanguage(lang);
  for (final translation in translations) {
    if (translation.resourceId == targetId) {
      return cleanTranslation(translation.text);
    }
  }
  final position = switch (lang) {
    'tr' => 0,
    'fr' => 1,
    _ => 2,
  };
  final positional = position < translations.length
      ? cleanTranslation(translations[position].text)
      : '';
  if (positional.isNotEmpty) return positional;
  for (final translation in translations) {
    final text = cleanTranslation(translation.text);
    if (text.isNotEmpty) return text;
  }
  return '';
}

final RegExp _footnote = RegExp(
  r'<sup[^>]*>.*?</sup>',
  caseSensitive: false,
  dotAll: true,
);
final RegExp _tag = RegExp('<[^>]*>');
final RegExp _spaces = RegExp(r'[ \t]{2,}');
final RegExp _spaceBeforePunctuation = RegExp(r' ([,.;:!?])');

const Map<String, String> _entities = {
  '&quot;': '"',
  '&#39;': "'",
  '&apos;': "'",
  '&lt;': '<',
  '&gt;': '>',
  '&nbsp;': ' ',
  '&amp;': '&',
};

/// [raw] without footnotes, tags or HTML entities, spaces normalised.
String cleanTranslation(String raw) {
  var text = raw.replaceAll(_footnote, '').replaceAll(_tag, '');
  _entities.forEach((entity, value) => text = text.replaceAll(entity, value));
  return text
      .replaceAll(_spaces, ' ')
      .replaceAllMapped(_spaceBeforePunctuation, (m) => m.group(1)!)
      .trim();
}
