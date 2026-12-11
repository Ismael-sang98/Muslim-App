/// Build-time environment, injected with
/// `flutter run|build --dart-define-from-file=env/<flavor>.json`.
///
/// See docs/02_TRD_SPECIFICATION_TECHNIQUE.md §8. Never log [quranApiKey].
abstract final class AppEnv {
  /// quran.com v4 `X-Auth-Token`. Empty when the build has no key.
  static const String quranApiKey = String.fromEnvironment('QURAN_API_KEY');

  /// Whether online Quran features are available in this build.
  /// When `false`, every quran.com call fails with `QURAN_KEY_MISSING`
  /// without any network request.
  static const bool hasQuranApiKey = quranApiKey != '';

  /// Base URL of the Diyanet proxy (v1 endpoints, ADR 0001).
  static const String prayerApiBaseUrl = String.fromEnvironment(
    'PRAYER_API_BASE_URL',
    defaultValue: 'https://api-diyanet-horaires.vercel.app',
  );
}
