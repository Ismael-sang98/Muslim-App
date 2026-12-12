import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/data/quran_audio_catalog_repository.dart';
import 'package:namaz_vakti/features/quran/data/quran_audio_codec.dart';
import 'package:namaz_vakti/features/quran/data/quran_audio_prefs_repository.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/full_surah_bookmark.dart';

import '../../../helpers/fake_quran.dart';

void main() {
  late InMemoryQuranCacheStore store;
  late FakeQuranApi api;

  setUp(() {
    store = InMemoryQuranCacheStore();
    api = FakeQuranApi();
  });

  group('QuranAudioCodec', () {
    test('reciters: translated name first, invalid ids dropped', () {
      expect(
        QuranAudioCodec.chapterReciters([
          {
            'id': 7,
            'name': 'Mishari',
            'translated_name': {'name': 'Mişari'},
          },
          {'id': 3, 'name': 'Sudais'},
          {'id': 0, 'name': 'Nobody'},
          {'name': 'No id'},
        ]),
        const [
          ChapterReciter(id: 7, name: 'Mişari'),
          ChapterReciter(id: 3, name: 'Sudais'),
        ],
      );
    });

    test('files: surahs 1–114 with a URL only', () {
      final files = QuranAudioCodec.chapterAudioFiles([
        {'chapter_id': 1, 'audio_url': 'https://a/1.mp3', 'file_size': 9},
        {'chapter_id': 115, 'audio_url': 'https://a/115.mp3'},
        {'chapter_id': 2, 'audio_url': ''},
      ]);
      expect(files.single.chapterId, 1);
      expect(files.single.fileSize, 9);
      expect(files.single.format, 'mp3');
    });

    test('verse reciters keep name and style', () {
      final reciters = QuranAudioCodec.verseReciters([
        {'id': 7, 'reciter_name': 'Alafasy', 'style': 'Murattal'},
      ]);
      expect(reciters.single.name, 'Alafasy');
      expect(reciters.single.style, 'Murattal');
    });
  });

  group('QuranAudioCatalogRepository (docs/04 §3.3 caches)', () {
    QuranAudioCatalogRepository repository() =>
        QuranAudioCatalogRepository(api, store);

    test('a fresh list replaces the cache', () async {
      api.chapterReciters = [
        {'id': 7, 'name': 'Mishari'},
      ];
      await repository().chapterReciters('fr');
      expect(store.values['chapter_reciters_fr'], isNotNull);
    });

    test('offline: the cached reciters and files are used', () async {
      store.values['chapter_reciters_tr'] = jsonEncode([
        {'id': 7, 'name': 'Mishari'},
      ]);
      store.values['chapter_audio_files_7'] = jsonEncode([
        {'chapter_id': 1, 'audio_url': 'https://a/1.mp3'},
      ]);
      api.failure = Exception('offline');
      expect((await repository().chapterReciters('tr')).single.id, 7);
      expect((await repository().chapterAudioFiles(7)).single.chapterId, 1);
    });

    test('offline without cache: the error surfaces', () async {
      api.failure = Exception('offline');
      await expectLater(repository().chapterAudioFiles(7), throwsException);
    });

    test('an empty answer does not erase the cache', () async {
      store.values['chapter_audio_files_7'] = jsonEncode([
        {'chapter_id': 1, 'audio_url': 'https://a/1.mp3'},
      ]);
      await repository().chapterAudioFiles(7);
      expect(store.values['chapter_audio_files_7'], contains('1.mp3'));
    });
  });

  group('QuranAudioPrefsRepository', () {
    QuranAudioPrefsRepository prefs() => QuranAudioPrefsRepository(store);

    test('verse reciter defaults to 7, surah reciter to none', () {
      expect(prefs().readVerseReciterId(), 7);
      expect(prefs().readChapterReciterId(), isNull);
      store.values['selected_reciter'] = 'abc';
      expect(prefs().readVerseReciterId(), 7);
    });

    test('reciters are stored as strings under their v1 keys', () async {
      await prefs().writeVerseReciterId(3);
      await prefs().writeChapterReciterId(12);
      expect(store.values['selected_reciter'], '3');
      expect(store.values['selected_chapter_reciter'], '12');
      expect(prefs().readChapterReciterId(), 12);
    });

    test('bookmark round-trip; an unreadable one is deleted', () async {
      await prefs().writeBookmark(
        FullSurahResumeBookmark(
          reciterId: 7,
          chapterId: 36,
          surahName: 'Ya-Sin',
          reciterName: 'R',
          position: const Duration(minutes: 3),
          duration: const Duration(minutes: 20),
          updatedAtMilliseconds: 1,
        ),
      );
      expect(prefs().readBookmark()?.position, const Duration(minutes: 3));
      store.values['full_surah_last_listening_v1'] = '{broken';
      expect(prefs().readBookmark(), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(store.values.containsKey('full_surah_last_listening_v1'), isFalse);
    });
  });
}
