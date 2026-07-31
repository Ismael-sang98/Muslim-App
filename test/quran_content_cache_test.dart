import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:namaz_vakti/core/hive/hive_service.dart';

void main() {
  late Directory temporaryDirectory;

  setUpAll(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'namaz_quran_cache_test_',
    );
    Hive.init(temporaryDirectory.path);
    await Hive.openBox<String>('quran_cache');
    await Hive.openLazyBox<String>('quran_content_cache');
  });

  tearDownAll(() async {
    await Hive.close();
    await temporaryDirectory.delete(recursive: true);
  });

  test(
    'lazy Quran content cache keeps only the 18 most recent surahs',
    () async {
      for (var chapterId = 1; chapterId <= 19; chapterId++) {
        await HiveService.saveQuranSurahCache(chapterId, 'surah-$chapterId');
      }

      expect(HiveService.quranContentCacheBox.length, 18);
      expect(await HiveService.quranContentCacheBox.get('surah_1_v3'), isNull);
      expect(
        await HiveService.quranContentCacheBox.get('surah_19_v3'),
        'surah-19',
      );

      // Reading chapter 2 makes it recent, so chapter 3 is evicted next.
      expect(await HiveService.readQuranSurahCache(2), 'surah-2');
      await HiveService.saveQuranSurahCache(20, 'surah-20');
      expect(
        await HiveService.quranContentCacheBox.get('surah_2_v3'),
        'surah-2',
      );
      expect(await HiveService.quranContentCacheBox.get('surah_3_v3'), isNull);
    },
  );
}
