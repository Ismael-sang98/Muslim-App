import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/audio_rules.dart';
import 'package:namaz_vakti/features/quran/domain/surah.dart';

FullSurahTrack track(int id, {bool available = true, String? name}) =>
    FullSurahTrack(
      chapterId: id,
      name: name ?? 'Surah $id',
      arabicName: 'سورة $id',
      url: available ? 'https://cdn/$id.mp3' : null,
    );

void main() {
  test('verse keys: surah, verse number and reading order', () {
    expect(surahIdOfVerseKey('2:255'), 2);
    expect(surahIdOfVerseKey('x', fallback: 9), 9);
    expect(verseNumberOfVerseKey('2:255'), 255);
    expect(verseNumberOfVerseKey('2'), isNull);
    expect(orderedVerseKeys(['2:10', '1:7', '2:2', '1:1']), [
      '1:1',
      '1:7',
      '2:2',
      '2:10',
    ]);
  });

  group('nextPlayableTrackIndex (PRD M10.2 auto-advance)', () {
    final tracks = [
      track(1),
      track(2, available: false),
      track(3, available: false),
      track(4),
    ];
    bool available(FullSurahTrack t) => t.isAvailable;

    test('skips the unavailable tracks forward and backward', () {
      expect(nextPlayableTrackIndex(tracks, 0, 1, available), 3);
      expect(nextPlayableTrackIndex(tracks, 3, -1, available), 0);
    });

    test('a downloaded track is playable without URL', () {
      expect(
        nextPlayableTrackIndex(
          tracks,
          0,
          1,
          (t) => t.isAvailable || t.chapterId == 2,
        ),
        1,
      );
    });

    test('null past either end', () {
      expect(nextPlayableTrackIndex(tracks, 3, 1, available), isNull);
      expect(nextPlayableTrackIndex(tracks, 0, -1, available), isNull);
      expect(nextPlayableTrackIndex(tracks, 0, 1, (_) => false), isNull);
    });
  });

  test('filterTracks matches name (accent-free), Arabic and number', () {
    final tracks = [track(1, name: 'Al-Fatihah'), track(36, name: 'Ya-Sin')];
    expect(filterTracks(tracks, ''), tracks);
    expect(filterTracks(tracks, 'fati').single.chapterId, 1);
    expect(filterTracks(tracks, ' 36 ').single.chapterId, 36);
    expect(filterTracks(tracks, 'سورة 36').single.chapterId, 36);
    expect(filterTracks(tracks, 'zzz'), isEmpty);
  });

  test('formatAudioSize in MB, null when unknown', () {
    expect(formatAudioSize(0), isNull);
    expect(formatAudioSize(8808038), '8.4 MB');
    expect(formatAudioSize(38797312), '37 MB');
  });

  test('fullSurahTracks gives every surah its file, if any', () {
    const surahs = [
      Surah(
        id: 1,
        nameSimple: 'Al-Fatihah',
        nameArabic: 'الفاتحة',
        versesCount: 7,
      ),
      Surah(
        id: 2,
        nameSimple: 'Al-Baqarah',
        nameArabic: 'البقرة',
        versesCount: 286,
      ),
    ];
    final tracks = fullSurahTracks(surahs, const [
      ChapterAudioFile(chapterId: 2, url: 'https://cdn/2.mp3', fileSize: 9),
    ]);
    expect(tracks.map((t) => t.isAvailable), [false, true]);
    expect(tracks.last.fileSize, 9);
    expect(tracks.first.name, 'Al-Fatihah');
  });
}
