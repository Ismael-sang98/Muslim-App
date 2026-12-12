import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/data/quran_download_codec.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/download_queue.dart';

const _mib = 1024 * 1024;

void main() {
  test('getState: running queue with its surahs', () {
    final state = downloadQueueFromNative({
      'status': 'running',
      'queue': [
        {'reciter_id': 7, 'chapter_id': 2, 'name': 'Al-Baqarah'},
        {'reciter_id': 7, 'name': 'no chapter: ignored'},
      ],
      'total': 3,
      'completed': 1,
      'progress': 0.25,
      'current_chapter': 2,
      'wifi_only': false,
    }, wifiOnly: true);
    expect(state.status, DownloadQueueStatus.running);
    expect(state.pending, [
      const QueuedSurah(reciterId: 7, chapterId: 2, name: 'Al-Baqarah'),
    ]);
    expect(state.current?.chapterId, 2);
    expect((state.total, state.completed, state.progress), (3, 1, 0.25));
    expect(state.wifiOnly, isFalse);
  });

  test('getState: idle keeps the saved Wi-Fi preference', () {
    final state = downloadQueueFromNative({
      'status': 'idle',
      'wifi_only': true,
    }, wifiOnly: false);
    expect(state, const DownloadQueueState(wifiOnly: false));
  });

  test('DEF-15: a status left « running » with an empty queue reads idle', () {
    final state = downloadQueueFromNative({
      'status': 'running',
      'queue': <Object?>[],
      'progress': 0.7,
    }, wifiOnly: true);
    expect(state, const DownloadQueueState());
    expect(state.status.isActive, isFalse);
    expect(
      downloadQueueFromNative({
        'status': 'complete',
        'queue': <Object?>[],
        'total': 2,
        'completed': 2,
      }, wifiOnly: true).isComplete,
      isTrue,
    );
  });

  test('start: insufficient storage reports files + 50 MiB (§5.13)', () {
    final result = downloadStartFromNative({
      'status': 'insufficient_storage',
      'required_bytes': 120 * _mib,
      'available_bytes': 100 * _mib,
    });
    expect(result.outcome, DownloadStartOutcome.insufficientStorage);
    expect(result.requiredBytes, 170 * _mib);
    expect(result.availableBytes, 100 * _mib);
    expect(
      downloadStartFromNative({'status': 'waiting_wifi'}).outcome,
      DownloadStartOutcome.noWifi,
    );
  });

  test('start entry follows the channel contract (TRD §4)', () {
    const track = FullSurahTrack(
      chapterId: 1,
      name: 'Al-Fatihah',
      arabicName: 'الفاتحة',
      url: 'https://cdn/1.mp3',
      fileSize: 42,
    );
    expect(downloadEntry(7, track), {
      'reciter_id': 7,
      'chapter_id': 1,
      'name': 'Al-Fatihah',
      'arabic_name': 'الفاتحة',
      'url': 'https://cdn/1.mp3',
      'file_size': 42,
      'format': 'mp3',
    });
  });
}
