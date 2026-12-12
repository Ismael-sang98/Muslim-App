import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/download_queue.dart';
import 'package:namaz_vakti/features/quran/domain/download_rules.dart';

const _mib = 1024 * 1024;

void main() {
  group('requiredStorage (PRD §5.13)', () {
    test('3 surahs of 40 MiB need 170 MiB', () {
      expect(requiredStorage([40 * _mib, 40 * _mib, 40 * _mib]), 170 * _mib);
    });

    test('an empty batch still keeps the margin; negative sizes count 0', () {
      expect(requiredStorage(const []), 50 * _mib);
      expect(requiredStorage([-5, 10]), 50 * _mib + 10);
    });
  });

  group('MP3 validation (INV-11)', () {
    test('accepts ID3 and MPEG frame headers, rejects an HTML page', () {
      expect(hasMp3Signature([0x49, 0x44, 0x33, 0x04, 0x00]), isTrue);
      expect(hasMp3Signature([0x00, 0xff, 0xfb, 0x90, 0x64]), isTrue);
      expect(hasMp3Signature('<html>error</html>'.codeUnits), isFalse);
      expect(hasMp3Signature(const []), isFalse);
    });

    test('a file is valid only from 1024 bytes and with a signature', () {
      const id3 = [0x49, 0x44, 0x33];
      expect(isValidAudioFile(size: 1024, header: id3), isTrue);
      expect(isValidAudioFile(size: 1023, header: id3), isFalse);
      expect(isValidAudioFile(size: 5000, header: '<html>'.codeUnits), isFalse);
    });
  });

  group('list helpers', () {
    FullSurahTrack t(int id, {String? url = 'u', int size = 10}) =>
        FullSurahTrack(
          chapterId: id,
          name: '$id',
          arabicName: '',
          url: url,
          fileSize: size,
        );
    final tracks = [t(1), t(2, url: null), t(3), t(4)];

    test('filters keep surah order', () {
      final ids = [
        for (final f in DownloadFilter.values)
          filterDownloadTracks(tracks, f, {3}).map((x) => x.chapterId).toList(),
      ];
      expect(ids, [
        [1, 2, 3, 4],
        [3],
        [1, 2, 4],
      ]);
    });

    test('« select visible » skips unavailable and downloaded surahs', () {
      expect(selectableChapters(tracks, {3}), {1, 4});
    });

    test('selection bytes and storage figures', () {
      expect(selectionBytes(tracks, {1, 3}), 20);
      expect(storageUsed({1: 100, 3: 50}), 150);
      expect(formatStorageSize(0), '0 MB');
      expect(formatStorageSize(8 * _mib + _mib ~/ 2), '8.5 MB');
      expect(formatStorageSize(120 * _mib), '120 MB');
      expect(formatStorageSize(1536 * _mib), '1.5 GB');
    });
  });

  group('native status mapping (docs/03 §2.6)', () {
    test('every native status, unknown values read as idle', () {
      expect(
        [
          'idle',
          'queued',
          'waiting_wifi',
          'running',
          'paused',
          'error',
          'complete',
          'weird',
          null,
        ].map(DownloadQueueStatus.parse),
        [
          DownloadQueueStatus.idle,
          DownloadQueueStatus.queued,
          DownloadQueueStatus.waitingWifi,
          DownloadQueueStatus.running,
          DownloadQueueStatus.paused,
          DownloadQueueStatus.error,
          DownloadQueueStatus.complete,
          DownloadQueueStatus.idle,
          DownloadQueueStatus.idle,
        ],
      );
    });

    test('only queued / running / waiting_wifi are active', () {
      expect(DownloadQueueStatus.values.where((s) => s.isActive).toSet(), {
        DownloadQueueStatus.queued,
        DownloadQueueStatus.running,
        DownloadQueueStatus.waitingWifi,
      });
    });

    test('start answers map to DownloadStartOutcome', () {
      expect(
        [
          'queued',
          'running',
          'waiting_wifi',
          'insufficient_storage',
          'empty',
        ].map(DownloadStartOutcome.fromNative),
        [
          DownloadStartOutcome.started,
          DownloadStartOutcome.started,
          DownloadStartOutcome.noWifi,
          DownloadStartOutcome.insufficientStorage,
          DownloadStartOutcome.empty,
        ],
      );
    });
  });

  group('DownloadQueueState', () {
    const a = QueuedSurah(reciterId: 7, chapterId: 2, name: 'B');
    const b = QueuedSurah(reciterId: 7, chapterId: 3, name: 'C');
    const running = DownloadQueueState(
      status: DownloadQueueStatus.running,
      pending: [a, b],
      total: 4,
      completed: 2,
      progress: 0.5,
      currentChapter: 2,
    );

    test('current surah, overall fraction and rows', () {
      expect(running.current, a);
      expect(running.fraction, 2.5 / 4);
      expect(running.rowStatus(7, 2), QueuedRowStatus.downloading);
      expect(running.rowStatus(7, 3), QueuedRowStatus.waiting);
      expect(running.rowStatus(8, 3), QueuedRowStatus.none);
      expect(running.holds(7, 3), isTrue);
    });

    test('paused: no current surah, the partial file still counts', () {
      const paused = DownloadQueueState(
        status: DownloadQueueStatus.paused,
        pending: [a, b],
        total: 4,
        completed: 2,
        progress: 0.5,
        currentChapter: 2,
      );
      expect(paused.current, isNull);
      expect(paused.fraction, 2.5 / 4);
      expect(paused.rowStatus(7, 2), QueuedRowStatus.waiting);
      expect(
        const DownloadQueueState(status: DownloadQueueStatus.complete).fraction,
        1,
      );
    });

    test('value equality: an identical poll is the same state', () {
      const same = DownloadQueueState(
        status: DownloadQueueStatus.running,
        pending: [
          QueuedSurah(reciterId: 7, chapterId: 2, name: 'B'),
          QueuedSurah(reciterId: 7, chapterId: 3, name: 'C'),
        ],
        total: 4,
        completed: 2,
        progress: 0.5,
        currentChapter: 2,
      );
      expect(same, running);
      expect(same.hashCode, running.hashCode);
      expect(running.copyWith(requiredBytes: 1), isNot(running));
    });
  });
}
