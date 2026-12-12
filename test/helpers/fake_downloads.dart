import 'package:namaz_vakti/features/quran/data/quran_download_repository.dart';
import 'package:namaz_vakti/features/quran/domain/audio_catalog.dart';
import 'package:namaz_vakti/features/quran/domain/download_queue.dart';

/// In-memory files and native queue for the download tests.
class FakeQuranDownloadRepository implements QuranDownloadRepository {
  /// `{reciterId: {chapterId: size}}`.
  final Map<int, Map<int, int>> files = {};
  DownloadQueueState queue = const DownloadQueueState();
  DownloadStartResult startResult = (
    outcome: DownloadStartOutcome.started,
    requiredBytes: 0,
    availableBytes: 0,
  );
  bool savedWifiOnly = true;
  int reads = 0;
  final List<String> calls = [];
  final List<({int reciterId, List<int> chapters, bool wifiOnly})> starts = [];

  @override
  bool get wifiOnly => savedWifiOnly;

  @override
  Future<void> setWifiOnly(bool value) async => savedWifiOnly = value;

  @override
  Future<Map<int, int>> downloadedFiles(int reciterId) async =>
      Map.of(files[reciterId] ?? const {});

  @override
  Future<void> deleteLocal(int reciterId, int chapterId) async {
    calls.add('delete $reciterId:$chapterId');
    files[reciterId]?.remove(chapterId);
  }

  @override
  Future<void> deleteAll(int reciterId) async {
    calls.add('deleteAll $reciterId');
    files.remove(reciterId);
  }

  @override
  Future<DownloadStartResult> startBatch({
    required int reciterId,
    required List<FullSurahTrack> tracks,
    required bool wifiOnly,
    required Map<String, String> labels,
  }) async {
    starts.add((
      reciterId: reciterId,
      chapters: [for (final track in tracks) track.chapterId],
      wifiOnly: wifiOnly,
    ));
    if (startResult.outcome == DownloadStartOutcome.started ||
        startResult.outcome == DownloadStartOutcome.noWifi) {
      queue = DownloadQueueState(
        status: startResult.outcome == DownloadStartOutcome.started
            ? DownloadQueueStatus.queued
            : DownloadQueueStatus.waitingWifi,
        pending: [
          for (final track in tracks)
            QueuedSurah(
              reciterId: reciterId,
              chapterId: track.chapterId,
              name: track.name,
            ),
        ],
        total: tracks.length,
        wifiOnly: wifiOnly,
      );
    }
    return startResult;
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> resume() async => calls.add('resume');

  @override
  Future<void> cancel() async {
    calls.add('cancel');
    queue = DownloadQueueState(wifiOnly: savedWifiOnly);
  }

  @override
  Future<DownloadQueueState> readState() async {
    reads++;
    return queue.hasQueue || queue.isComplete
        ? queue
        : queue.copyWith(wifiOnly: savedWifiOnly);
  }
}

/// A downloadable track of [chapterId] weighing [size] bytes.
FullSurahTrack track(int chapterId, {int size = 40 * 1024 * 1024}) =>
    FullSurahTrack(
      chapterId: chapterId,
      name: 'Surah $chapterId',
      arabicName: 'سورة',
      url: 'https://cdn/$chapterId.mp3',
      fileSize: size,
    );
