/// quran.com translation resource ids (GLOSSARY: `QuranTranslationId`).
abstract final class QuranTranslationId {
  static const int tr = 77;
  static const int fr = 31;

  /// Saheeh International.
  static const int en = 20;

  /// All ids, in the order sent to the `translations` query parameter.
  static const String all = '$tr,$fr,$en';

  /// Translation id for an app language (`tr`/`fr`, anything else ⇒ `en`).
  static int forLanguage(String lang) => switch (lang) {
    'tr' => tr,
    'fr' => fr,
    _ => en,
  };
}
