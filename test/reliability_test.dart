import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/audio/full_surah_download_service.dart';
import 'package:namaz_vakti/core/audio/full_surah_resume_data.dart';
import 'package:namaz_vakti/core/utils/hijri_converter.dart';
import 'package:namaz_vakti/core/utils/localized_names.dart';
import 'package:namaz_vakti/core/utils/prayer_schedule_validator.dart';
import 'package:namaz_vakti/core/utils/quran_cache_utils.dart';
import 'package:namaz_vakti/core/utils/qibla_calculator.dart';
import 'package:namaz_vakti/core/hive/models/horaires_jour_model.dart';
import 'package:namaz_vakti/features/home/home_provider.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

void main() {
  // ── HijriConverter ──────────────────────────────────────────────────────────
  group('HijriConverter', () {
    test('start of Ramadan 2024 → 1 Ramazan 1445 (real Diyanet anchor)', () {
      expect(
        HijriConverter.toHijriString(DateTime(2024, 3, 11)),
        '1 Ramazan 1445',
      );
    });

    test('characterization: known dates', () {
      expect(
        HijriConverter.toHijriString(DateTime(2026, 7, 11)),
        '25 Muharrem 1448',
      );
      expect(
        HijriConverter.toHijriString(DateTime(2000, 1, 1)),
        '24 Ramazan 1420',
      );
    });

    test('output is always "<day> <month> <year>" with a valid month', () {
      const validMonths = {
        'Muharrem',
        'Safer',
        'Rebiülevvel',
        'Rebiülahir',
        'Cemaziyelevvel',
        'Cemaziyelahir',
        'Recep',
        'Şaban',
        'Ramazan',
        'Şevval',
        'Zilkade',
        'Zilhicce',
      };
      // Walk a full year of dates and assert structural invariants.
      var d = DateTime(2025, 1, 1);
      for (var i = 0; i < 366; i++) {
        final s = HijriConverter.toHijriString(d);
        final parts = s.split(' ');
        expect(parts.length, 3, reason: 'bad format for $d: "$s"');
        final day = int.parse(parts[0]);
        expect(day, inInclusiveRange(1, 30), reason: '$d → $s');
        expect(validMonths, contains(parts[1]), reason: '$d → $s');
        expect(int.parse(parts[2]), greaterThan(1400));
        d = d.add(const Duration(days: 1));
      }
    });

    test('consecutive days never jump by more than one Hijri day', () {
      var d = DateTime(2025, 6, 1);
      int? prevDay;
      for (var i = 0; i < 90; i++) {
        final day = int.parse(HijriConverter.toHijriString(d).split(' ')[0]);
        if (prevDay != null) {
          final sameOrNext = day == prevDay + 1;
          final wrapped = day == 1; // new month
          expect(
            sameOrNext || wrapped,
            isTrue,
            reason: 'jump $prevDay → $day at $d',
          );
        }
        prevDay = day;
        d = d.add(const Duration(days: 1));
      }
    });
  });

  // ── HorairesJourModel ───────────────────────────────────────────────────────
  group('HorairesJourModel', () {
    test('fromJson normalizes Turkish API date to YYYY-MM-DD', () {
      final m = HorairesJourModel.fromJson({
        'date': '11 Temmuz 2026 Cumartesi',
        'imsak': '03:20',
        'gunes': '05:15',
        'ogle': '13:15',
        'ikindi': '17:10',
        'aksam': '20:45',
        'yatsi': '22:30',
      });
      expect(m.date, '2026-07-11');
      expect(m.imsak, '03:20');
      expect(m.yatsi, '22:30');
    });

    test('fromJson pads single-digit days and maps every month', () {
      expect(
        HorairesJourModel.fromJson({'date': '3 Ocak 2025 Cuma'}).date,
        '2025-01-03',
      );
      expect(
        HorairesJourModel.fromJson({'date': '9 Aralık 2025 Salı'}).date,
        '2025-12-09',
      );
    });

    test(
      'fromJson falls back gracefully on malformed date / missing times',
      () {
        final m = HorairesJourModel.fromJson({'date': 'garbage'});
        expect(m.date, 'garbage');
        expect(m.imsak, '00:00'); // default when absent
      },
    );

    test(
      'timeForPrayer returns the right field and 00:00 for unknown keys',
      () {
        final m = HorairesJourModel.fromJson({
          'date': '11 Temmuz 2026',
          'ogle': '13:15',
        });
        expect(m.timeForPrayer('ogle'), '13:15');
        expect(m.timeForPrayer('unknown'), '00:00');
      },
    );

    test('timeAsDateTime combines the prayer time with the reference date', () {
      final m = HorairesJourModel.fromJson({
        'date': '11 Temmuz 2026',
        'ikindi': '17:05',
      });
      final dt = m.timeAsDateTime('ikindi', DateTime(2026, 7, 11));
      expect(dt, DateTime(2026, 7, 11, 17, 5));
    });

    test('prayerKeys are the canonical six in order', () {
      expect(HorairesJourModel.prayerKeys, [
        'imsak',
        'gunes',
        'ogle',
        'ikindi',
        'aksam',
        'yatsi',
      ]);
    });
  });

  // ── Localized names ─────────────────────────────────────────────────────────
  group('prayer schedule rollover', () {
    final schedules = [
      HorairesJourModel.fromJson({
        'date': '30 Temmuz 2026 Perşembe',
        'imsak': '03:48',
        'gunes': '05:48',
        'ogle': '13:15',
        'ikindi': '17:05',
        'aksam': '20:31',
        'yatsi': '22:20',
      }),
      HorairesJourModel.fromJson({
        'date': '31 Temmuz 2026 Cuma',
        'imsak': '03:50',
        'gunes': '05:49',
        'ogle': '13:15',
        'ikindi': '17:04',
        'aksam': '20:30',
        'yatsi': '22:18',
      }),
    ];

    test('after yatsi uses the real imsak time from tomorrow', () {
      final next = nextPrayerFromSchedule(
        schedules,
        DateTime(2026, 7, 30, 22, 21),
      );

      expect(next?.prayerKey, 'imsak');
      expect(next?.timeString, '03:50');
      expect(next?.scheduledAt, DateTime(2026, 7, 31, 3, 50));
    });

    test('after midnight selects the new day schedule', () {
      final next = nextPrayerFromSchedule(
        schedules,
        DateTime(2026, 7, 31, 0, 1),
      );

      expect(next?.prayerKey, 'imsak');
      expect(next?.timeString, '03:50');
      expect(
        prayerScheduleForDate(schedules, DateTime(2026, 7, 31))?.date,
        '2026-07-31',
      );
    });

    test('returns no fabricated next prayer when tomorrow is unavailable', () {
      final next = nextPrayerFromSchedule([
        schedules.first,
      ], DateTime(2026, 7, 30, 22, 21));

      expect(next, isNull);
    });
  });

  group('monthly prayer schedule validation', () {
    List<HorairesJourModel> completeJulySchedule() =>
        List.generate(31, (index) {
          final day = index + 1;
          return HorairesJourModel.fromJson({
            'date': '$day Temmuz 2026',
            'imsak': '03:48',
            'gunes': '05:48',
            'ogle': '13:15',
            'ikindi': '17:05',
            'aksam': '20:31',
            'yatsi': '22:20',
          });
        });

    test('accepts a complete month with valid prayer times', () {
      expect(
        isPrayerScheduleValidForMonth(completeJulySchedule(), '2026-07'),
        isTrue,
      );
    });

    test('rejects an incomplete month so it cannot replace the cache', () {
      final schedule = completeJulySchedule()..removeLast();
      expect(isPrayerScheduleValidForMonth(schedule, '2026-07'), isFalse);
    });

    test('rejects missing or malformed prayer times', () {
      final missingTime = completeJulySchedule();
      missingTime[10].imsak = '00:00';
      expect(isPrayerScheduleValidForMonth(missingTime, '2026-07'), isFalse);

      final malformedTime = completeJulySchedule();
      malformedTime[10].yatsi = '25:90';
      expect(isPrayerScheduleValidForMonth(malformedTime, '2026-07'), isFalse);
    });

    test('rejects a schedule belonging to another month', () {
      expect(
        isPrayerScheduleValidForMonth(completeJulySchedule(), '2026-08'),
        isFalse,
      );
    });

    test('deduplicates a month and keeps next month first day', () {
      final july = completeJulySchedule();
      final duplicate = HorairesJourModel.fromJson({
        'date': '31 Temmuz 2026',
        'imsak': '03:49',
        'gunes': '05:49',
        'ogle': '13:15',
        'ikindi': '17:04',
        'aksam': '20:30',
        'yatsi': '22:18',
      });
      final augustFirst = HorairesJourModel.fromJson({
        'date': '1 Ağustos 2026',
        'imsak': '03:51',
        'gunes': '05:50',
        'ogle': '13:15',
        'ikindi': '17:04',
        'aksam': '20:29',
        'yatsi': '22:17',
      });

      final result = prayerScheduleForMonth([
        ...july,
        duplicate,
        augustFirst,
      ], '2026-07');

      expect(result, hasLength(32));
      expect(result[30].imsak, '03:49');
      expect(result.last.date, '2026-08-01');
    });

    test('keeps only complete months from a multi-month response', () {
      final partialAugust = [
        HorairesJourModel.fromJson({
          'date': '1 Ağustos 2026',
          'imsak': '03:51',
          'gunes': '05:50',
          'ogle': '13:15',
          'ikindi': '17:04',
          'aksam': '20:29',
          'yatsi': '22:17',
        }),
      ];

      final result = completePrayerSchedulesByMonth([
        ...completeJulySchedule(),
        ...partialAugust,
      ]);

      expect(result.keys, contains('2026-07'));
      expect(result.keys, isNot(contains('2026-08')));
    });
  });

  group('Qibla bearing', () {
    test('calculates known bearings from Istanbul and New York', () {
      expect(calculateQiblaBearing(41.0082, 28.9784), closeTo(151.6, 0.2));
      expect(calculateQiblaBearing(40.7128, -74.0060), closeTo(58.5, 0.2));
    });

    test('always returns a normalized compass bearing', () {
      for (final point in [
        (48.8566, 2.3522),
        (-33.8688, 151.2093),
        (35.6762, 139.6503),
      ]) {
        final bearing = calculateQiblaBearing(point.$1, point.$2);
        expect(bearing, greaterThanOrEqualTo(0));
        expect(bearing, lessThan(360));
      }
    });
  });

  group('Quran audio download validation', () {
    test('accepts ID3 and MPEG frame headers but rejects an HTML response', () {
      expect(hasMp3Signature([0x49, 0x44, 0x33, 0x04, 0x00]), isTrue);
      expect(hasMp3Signature([0x00, 0xff, 0xfb, 0x90, 0x64]), isTrue);
      expect(hasMp3Signature('<html>error</html>'.codeUnits), isFalse);
    });
  });

  group('Quran full-surah listening bookmark', () {
    test('round-trips the last reciter, surah and exact position', () {
      final bookmark = FullSurahResumeData(
        reciterId: 7,
        chapterId: 36,
        surahName: 'Ya-Sin',
        reciterName: 'Reciter',
        positionMilliseconds: 754000,
        durationMilliseconds: 1200000,
        updatedAtMilliseconds: 42,
      );

      final restored = FullSurahResumeData.decode(bookmark.encode());

      expect(restored?.reciterId, 7);
      expect(restored?.chapterId, 36);
      expect(restored?.position, const Duration(minutes: 12, seconds: 34));
      expect(restored?.duration, const Duration(minutes: 20));
    });

    test('rejects malformed bookmarks and clamps an invalid position', () {
      expect(FullSurahResumeData.decode('{broken'), isNull);
      expect(
        FullSurahResumeData.decode(
          '{"reciter_id":7,"chapter_id":115,"position_ms":1}',
        ),
        isNull,
      );
      final restored = FullSurahResumeData.decode(
        '{"reciter_id":7,"chapter_id":2,"position_ms":9000,'
        '"duration_ms":5000}',
      );
      expect(restored?.position, const Duration(seconds: 5));
    });
  });

  group('Quran cache validation', () {
    Map<String, dynamic> verse(int chapterId, int number) => {
      'verse_key': '$chapterId:$number',
      'verse_number': number,
      'text_uthmani': 'نص عربي',
      'translations': [
        {'resource_id': 1, 'text': 'Türkçe'},
        {'resource_id': 2, 'text': 'Français'},
        {'resource_id': 3, 'text': 'English'},
      ],
    };

    test('rejects corrupted JSON without throwing', () {
      expect(decodeQuranMapList('{broken'), isNull);
      expect(decodeQuranMap('[1, 2]'), isNull);
    });

    test('accepts a complete ordered surah and rejects partial data', () {
      final verses = [verse(1, 1), verse(1, 2), verse(1, 3)];
      expect(isValidQuranVerses(verses, 1, expectedCount: 3), isTrue);
      expect(
        isValidQuranVerses(verses.take(2).toList(), 1, expectedCount: 3),
        isFalse,
      );

      final wrongOrder = [verse(1, 2), verse(1, 1), verse(1, 3)];
      expect(isValidQuranVerses(wrongOrder, 1), isFalse);
    });

    test('migrates a legacy verse index to an exact verse number', () {
      expect(
        normalizeLastRead({
          'surahId': 2,
          'surahName': 'Al-Baqarah',
          'verseIndex': 254,
        }),
        {
          'surahId': 2,
          'surahName': 'Al-Baqarah',
          'verseNumber': 255,
          'verseIndex': 254,
        },
      );
      expect(normalizeLastRead({'surahId': 999}), isNull);
    });

    test('keeps valid favorites and removes duplicates or malformed rows', () {
      final normalized = normalizeQuranFavorites([
        {'surahId': 2, 'verseNumber': 255, 'verseKey': '2:255'},
        {'surahId': 2, 'verseNumber': 255, 'verseKey': '2:255'},
        {'surahId': 2, 'verseNumber': 0, 'verseKey': 'bad'},
      ]);

      expect(normalized, hasLength(1));
      expect(normalized.single['verseKey'], '2:255');
    });

    test('bounds the on-disk surah cache using least-recently-used order', () {
      final initial = List<int>.generate(18, (index) => index + 1);
      final updated = boundedSurahCacheOrder(initial, accessedChapterId: 19);
      expect(updated, hasLength(18));
      expect(updated, isNot(contains(1)));
      expect(updated.last, 19);

      final refreshed = boundedSurahCacheOrder(updated, accessedChapterId: 2);
      expect(refreshed.last, 2);
      expect(refreshed.toSet(), hasLength(refreshed.length));
    });
  });

  // ─── Localized names ─────────────────────────────────────────────────────────────────────────
  group('localized names', () {
    test('months differ per language and are 1-indexed', () {
      expect(localizedMonth('tr', 7), 'Temmuz');
      expect(localizedMonth('en', 7), 'July');
      expect(localizedMonth('fr', 7), 'juillet');
      expect(localizedMonth('tr', 0), ''); // out of range
      expect(localizedMonth('tr', 13), '');
    });

    test('weekdays: 1=Monday … 7=Sunday', () {
      expect(localizedWeekdayShort('tr', 1), 'Pzt');
      expect(localizedWeekdayFull('en', 6), 'Saturday');
      expect(localizedWeekdayFull('fr', 7), 'dimanche');
    });

    test('compass points localize (TR K/G/D/B, FR uses O/SO/NO)', () {
      expect(compassLabel('tr', 'N'), 'K');
      expect(compassLabel('tr', 'W'), 'B');
      expect(compassLabel('tr', 'SW'), 'GB');
      expect(compassLabel('fr', 'W'), 'O');
      expect(compassLabel('fr', 'NW'), 'NO');
      expect(compassLabel('en', 'W'), 'W'); // English unchanged
    });

    test('prayerName resolves via AppLocalizations per language', () {
      final tr = lookupAppLocalizations(const Locale('tr'));
      final en = lookupAppLocalizations(const Locale('en'));
      expect(prayerName(tr, 'ogle'), 'Öğle');
      expect(prayerName(en, 'ogle'), 'Dhuhr');
      expect(prayerName(tr, 'unknown'), 'unknown'); // fallback
    });
  });
}
