import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/api_exceptions.dart';
import 'package:namaz_vakti/core/api/quran_api_service.dart';
import 'package:namaz_vakti/core/config/app_env.dart';
import 'package:namaz_vakti/core/config/quran_translation_id.dart';

void main() {
  group('QURAN_KEY_MISSING (DEF-22)', () {
    test(
      'DEF-22: without an API key every quran.com call fails fast, offline',
      () async {
        final service = QuranApiService();
        final stopwatch = Stopwatch()..start();

        await expectLater(
          service.fetchChapters(),
          throwsA(isA<QuranKeyMissingException>()),
        );
        await expectLater(
          service.search('rahman', QuranTranslationId.fr),
          throwsA(isA<QuranKeyMissingException>()),
        );
        await expectLater(
          service.fetchChapterReciters(),
          throwsA(isA<QuranKeyMissingException>()),
        );

        // Rejected by the interceptor: no socket is ever opened.
        expect(stopwatch.elapsed, lessThan(const Duration(seconds: 1)));
      },
      skip: AppEnv.hasQuranApiKey
          ? 'Run without --dart-define QURAN_API_KEY'
          : false,
    );
  });

  group('QuranTranslationId', () {
    test('maps app languages to quran.com resource ids', () {
      expect(QuranTranslationId.forLanguage('tr'), 77);
      expect(QuranTranslationId.forLanguage('fr'), 31);
      expect(QuranTranslationId.forLanguage('en'), 20);
      expect(QuranTranslationId.forLanguage('de'), 20);
      expect(QuranTranslationId.all, '77,31,20');
    });
  });
}
