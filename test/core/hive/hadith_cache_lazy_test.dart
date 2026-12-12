import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:namaz_vakti/core/hive/hive_service.dart';

import '../../helpers/hive_test_env.dart';

/// Writes `hadith_cache` as a previous launch left it: schema [schema] and
/// three cached editions.
Future<void> _seedCache({String schema = '2'}) async {
  final box = await Hive.openBox<String>('hadith_cache');
  await box.putAll({
    '__schema__': schema,
    'tur-bukhari': '{"metadata":{"name":"Buhari"},"hadiths":[]}',
    'eng-qudsi': '{"metadata":{"name":"Qudsi"},"hadiths":[]}',
    'fra-muslim': '{"metadata":{"name":"Muslim"},"hadiths":[]}',
  });
  await box.close();
}

void main() {
  final hive = HiveTestEnv();
  setUp(hive.setUp);
  tearDown(hive.tearDown);

  test(
    'DEF-16: hadith_cache opens lazily — no edition loaded at startup',
    () async {
      await _seedCache();

      await HiveService.openBoxes();

      final box = HiveService.hadithCacheBox;
      expect(box, isA<LazyBox<String>>());
      // A regular (in-memory) box of that name was never opened.
      expect(() => Hive.box<String>('hadith_cache'), throwsA(isA<HiveError>()));
      // Keys are known; a value is read from disk only when asked for.
      expect(
        box.keys,
        containsAll(<String>['tur-bukhari', 'eng-qudsi', 'fra-muslim']),
      );
      expect(await box.get('eng-qudsi'), contains('Qudsi'));
    },
  );

  test('a stale schema clears the lazy cache and stamps the new one', () async {
    await _seedCache(schema: '1');

    await HiveService.openBoxes();

    final box = HiveService.hadithCacheBox;
    expect(box.keys, ['__schema__']);
    expect(await box.get('__schema__'), '2');
  });
}
