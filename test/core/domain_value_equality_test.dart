import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';
import 'package:namaz_vakti/features/onboarding/domain/city_catalog.dart';
import 'package:namaz_vakti/features/onboarding/domain/district_match.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_clock.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/download_queue.dart';
import 'package:namaz_vakti/features/quran/domain/reading_rules.dart';
import 'package:namaz_vakti/features/prayer_times/domain/data_freshness.dart';
import 'package:namaz_vakti/features/prayer_times/domain/monthly_prayer_schedule.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_data_state.dart';
import 'package:namaz_vakti/features/qibla/domain/qibla_status.dart';
import 'package:namaz_vakti/features/quran/domain/quran_user_data.dart';
import 'package:namaz_vakti/features/quran/domain/surah.dart';
import 'package:namaz_vakti/features/quran/domain/verse.dart';
import 'package:namaz_vakti/features/settings/domain/app_settings.dart';

import '../helpers/builders.dart';
import '../helpers/fake_clock.dart';

/// Value objects drive `select` rebuilds and state comparisons: equal
/// values must be `==` with the same hash, any changed field must differ.
void expectValue<T>(T a, T same, List<T> different) {
  expect(a, same);
  expect(a.hashCode, same.hashCode);
  for (final other in different) {
    expect(a == other, isFalse, reason: '$a vs $other');
  }
}

void main() {
  test('Verse and VerseTranslation', () {
    Verse verse({String text = 'In the name', int? id = 20}) => Verse(
      verseKey: '1:1',
      verseNumber: 1,
      arabic: 'بِسْمِ',
      translations: [VerseTranslation(text: text, resourceId: id)],
    );
    expectValue(verse(), verse(), [
      verse(text: 'Other'),
      verse(id: 31),
      const Verse(verseKey: '1:1', verseNumber: 1, arabic: 'بِسْمِ'),
    ]);
    expect(verse().surahId, 1);
  });

  test('LastRead and QuranFavorite', () {
    const read = LastRead(surahId: 2, surahName: 'Al-Baqarah', verseNumber: 3);
    expectValue(read, read.withVerse(3), [read.withVerse(4)]);
    QuranFavorite favorite({String lang = 'tr'}) => QuranFavorite(
      surahId: 1,
      surahName: 'Al-Fatihah',
      verseNumber: 1,
      verseKey: '1:1',
      arabic: 'بِسْمِ',
      translation: 'Rahman',
      lang: lang,
    );
    expectValue(favorite(), favorite(), [favorite(lang: 'fr')]);
  });

  test('Surah', () {
    const surah = Surah(
      id: 1,
      nameSimple: 'Al-Fatihah',
      nameArabic: 'الفاتحة',
      versesCount: 7,
    );
    expectValue(surah, surah, const [
      Surah(
        id: 1,
        nameSimple: 'Al-Fatihah',
        nameArabic: 'الفاتحة',
        versesCount: 8,
      ),
      Surah(
        id: 1,
        nameSimple: 'Al-Fatihah',
        nameArabic: 'الفاتحة',
        versesCount: 7,
        revelationPlace: RevelationPlace.makkah,
      ),
    ]);
  });

  test('AppSettings', () {
    const settings = AppSettings(districtId: '9541');
    expectValue(settings, const AppSettings(districtId: '9541'), const [
      AppSettings(districtId: '9206'),
      AppSettings(districtId: '9541', reminderMinutes: 20),
      AppSettings(districtId: '9541', enabledPrayers: {'imsak': false}),
    ]);
  });

  test('PrayerDataState', () {
    PrayerDataLoaded loaded({bool failed = false}) => PrayerDataLoaded(
      schedule: MonthlyPrayerSchedule(
        monthKey: '2026-12',
        days: monthDays('2026-12', fromDay: 11),
        cachedAt: referenceNow,
      ),
      freshness: DataFreshness.fresh,
      lastRequestFailed: failed,
    );
    expectValue<PrayerDataState>(loaded(), loaded(), [
      loaded(failed: true),
      const PrayerDataLoading(),
    ]);
    expectValue<PrayerDataState>(
      const PrayerDataError(PrayerDataErrorReason.noCity),
      const PrayerDataError(PrayerDataErrorReason.noCity),
      const [PrayerDataError(PrayerDataErrorReason.noData)],
    );
  });

  test('QiblaStatus: which states re-check on resume (PRD M6.2)', () {
    expectValue<QiblaStatus>(
      const QiblaReady(bearing: 151.6),
      const QiblaReady(bearing: 151.6),
      const [QiblaReady(bearing: 151.6, approximate: true), QiblaLoading()],
    );
    const retried = [
      QiblaServiceDisabled(),
      QiblaPermissionDenied(),
      QiblaPermissionDeniedForever(),
      QiblaUnavailable(),
    ];
    const kept = [
      QiblaLoading(),
      QiblaNoSensor(),
      QiblaPermissionRationale(),
      QiblaReady(bearing: 0),
    ];
    for (final status in retried) {
      expect(status.retriesOnResume, isTrue, reason: '$status');
    }
    for (final status in kept) {
      expect(status.retriesOnResume, isFalse, reason: '$status');
    }
  });
  test('Prayer values: DailyPrayerTimes and NextPrayer', () {
    expectValue(dayTimes('2026-12-11'), dayTimes('2026-12-11'), [
      dayTimes('2026-12-12'),
      dayTimes('2026-12-11', yatsi: '19:11'),
    ]);
    expect(dayTimes('2026-12-11').toString(), contains('2026-12-11'));
    NextPrayer next({String time = '13:04'}) => NextPrayer(
      key: PrayerKey.values.first,
      time: time,
      scheduledAt: referenceNow,
    );
    expectValue(next(), next(), [next(time: '13:05')]);
    expect(next().toString(), contains('NextPrayer'));
  });

  test('Places: District, Province and DistrictMatch', () {
    const district = District(id: '9541', name: 'İstanbul (Merkez)');
    expectValue(
      district,
      const District(id: '9541', name: 'İstanbul (Merkez)'),
      const [District(id: '9542', name: 'İstanbul (Merkez)')],
    );
    const province = Province(id: '539', name: 'İstanbul', districts: []);
    expectValue(
      province,
      const Province(id: '539', name: 'Other', districts: [district]),
      const [Province(id: '540', name: 'İstanbul', districts: [])],
    );
    expectValue(
      const DistrictMatch(province, district),
      const DistrictMatch(province, district),
      const [DistrictMatch(province, null)],
    );
  });

  test('Quran values: ChapterReciter and VerseReference', () {
    expectValue(
      const ChapterReciter(id: 7, name: 'Alafasy'),
      const ChapterReciter(id: 7, name: 'Alafasy'),
      const [ChapterReciter(id: 8, name: 'Alafasy')],
    );
    expectValue(
      const VerseReference(2, 255),
      const VerseReference(2, 255),
      const [VerseReference(2, 256), VerseReference(3, 255)],
    );
  });

  test('DownloadQueueState compares its pending items', () {
    const a = QueuedSurah(reciterId: 7, chapterId: 1, name: 'Al-Fatihah');
    const b = QueuedSurah(reciterId: 7, chapterId: 2, name: 'Al-Baqarah');
    expectValue(
      const DownloadQueueState(pending: [a, b]),
      const DownloadQueueState(pending: [a, b]),
      const [
        DownloadQueueState(pending: [a]),
        DownloadQueueState(pending: [b, a]),
      ],
    );
  });

  test('Hadith values', () {
    expectValue(
      const Hadith(number: 1, text: 'Actions'),
      const Hadith(number: 1, text: 'Actions'),
      const [Hadith(number: 1, text: 'Actions', grade: 'Sahih')],
    );
    expectValue(
      const HadithSection(number: 1, name: 'Revelation', first: 1, last: 7),
      const HadithSection(number: 1, name: 'Revelation', first: 1, last: 7),
      const [HadithSection(number: 1, name: 'Revelation', first: 1, last: 8)],
    );
    HadithFavorite favorite({int number = 1}) => HadithFavorite(
      edition: 'eng-bukhari',
      collectionName: 'Bukhari',
      number: number,
      text: 'Actions',
    );
    expectValue(favorite(), favorite(), [favorite(number: 2)]);
  });
}
