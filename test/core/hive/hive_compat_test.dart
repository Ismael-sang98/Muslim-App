import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:namaz_vakti/core/hive/hive_service.dart';
import 'package:namaz_vakti/core/hive/models/prayer_cache_model.dart';
import 'package:namaz_vakti/core/hive/models/settings_model.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_user_data_repository.dart';
import 'package:namaz_vakti/core/api/prayer_api_service.dart';
import 'package:namaz_vakti/features/prayer_times/data/prayer_times_repository.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';
import 'package:namaz_vakti/features/quran/data/quran_user_data_repository.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';
import 'package:namaz_vakti/features/settings/domain/app_settings.dart';

import '../../helpers/builders.dart';
import '../../helpers/fake_clock.dart';
import '../../helpers/hive_test_env.dart';

/// Writes the boxes exactly as v2.7.2 did (`git show v2.7.2:…`): same box
/// names, keys, adapters 0/1/2 and JSON shapes.
Future<void> _writeV272Data() async {
  final settingsBox = await Hive.openBox<SettingsModel>('settings');
  await settingsBox.put(
    0,
    settings(
      villeId: '9541',
      villeNom: 'İstanbul',
      langue: 'fr',
      themeMode: 'light',
      minutesAvantRappel: 20,
      notifications: const {
        'imsak': true,
        'gunes': false,
        'ogle': true,
        'ikindi': false,
        'aksam': true,
        'yatsi': true,
      },
    ),
  );

  final cacheBox = await Hive.openBox<PrayerCacheModel>('prayer_cache');
  final december = PrayerCacheModel()
    ..moisAnnee = '2026-12'
    ..villeId = '9541'
    ..horairesMensuels = monthSchedule('2026-12')
    ..cachedAt = referenceNow.subtract(const Duration(hours: 2));
  await cacheBox.put(PrayerCacheModel.keyFor('9541', '2026-12'), december);

  final quran = await Hive.openBox<String>('quran_cache');
  await quran.put(
    'last_read',
    jsonEncode({
      'surahId': 2,
      'surahName': 'Al-Baqarah',
      'verseNumber': 255,
      'verseIndex': 254,
    }),
  );
  // v2.7.2 favourites carry `trText` and no `lang`.
  await quran.put(
    'favorites',
    jsonEncode([
      {
        'surahId': 1,
        'surahName': 'Al-Fatihah',
        'verseNumber': 1,
        'verseKey': '1:1',
        'arabic': 'بِسْمِ ٱللَّهِ',
        'trText': 'Rahman ve Rahîm olan Allah’ın adıyla',
      },
    ]),
  );
  await quran.put('arabic_font_size', '28.0');

  final hadithFavorites = await Hive.openBox<String>('hadith_favorites');
  await hadithFavorites.put(
    'eng-bukhari#1',
    jsonEncode({
      'edition': 'eng-bukhari',
      'collectionName': 'Sahih al-Bukhari',
      'number': 1,
      'text': 'Actions are by intentions',
      'grade': '',
    }),
  );
  final progress = await Hive.openBox<String>('hadith_progress');
  await progress.put('bukhari', '42');

  await Hive.close();
}

void main() {
  final hive = HiveTestEnv();
  setUp(hive.setUp);
  tearDown(hive.tearDown);

  test('v2.7.2 data is read intact after the update (docs/08 §2)', () async {
    await _writeV272Data();
    await HiveService.openBoxes();

    final settings = HiveSettingsRepository(
      () => HiveService.settingsBox,
    ).read();
    expect(settings.districtId, '9541');
    expect(settings.districtName, 'İstanbul');
    expect(settings.language, AppLanguage.fr);
    expect(settings.themeMode, AppThemeMode.light);
    expect(settings.reminderMinutes, 20);
    expect(settings.enabledPrayers['gunes'], isFalse);
    expect(settings.enabledPrayers['ikindi'], isFalse);

    final prayer = PrayerTimesRepository(
      PrayerApiService(),
      () => HiveService.cacheBox,
      FixedClock().call,
    );
    final month = prayer.readCachedMonth('9541', '2026-12');
    expect(month, isNotNull);
    expect(month!.days, hasLength(31));

    const quran = QuranUserDataRepository(HiveQuranCacheStore());
    final lastRead = quran.readLastRead()!;
    expect((lastRead.surahId, lastRead.verseNumber), (2, 255));
    final favorite = quran.readFavorites().single;
    expect(favorite.verseKey, '1:1');
    expect(favorite.lang, 'tr');
    expect(favorite.translation, startsWith('Rahman'));
    expect(quran.readArabicFontSize(), 28);

    final hadith = HadithUserDataRepository(
      HiveService.hadithFavoritesBox,
      HiveService.hadithProgressBox,
    );
    expect(hadith.favorites().single.key, 'eng-bukhari#1');
    expect(hadith.progress('bukhari'), 42);
  });
}
