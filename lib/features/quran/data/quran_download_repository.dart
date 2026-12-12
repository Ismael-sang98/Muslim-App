import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/hive/hive_service.dart';
import '../../../core/platform/quran_download_channel.dart';
import '../domain/audio_catalog.dart';
import '../domain/download_queue.dart';
import 'local_surah_audio.dart';
import 'quran_download_codec.dart';
import 'surah_audio_files.dart';

typedef DownloadStartResult = ({
  DownloadStartOutcome outcome,
  int requiredBytes,
  int availableBytes,
});

/// Offline surahs (TRD §5): local files plus the native queue. Wi-Fi only
/// means « unmetered » (Wi-Fi or Ethernet), decided by the native side alone
/// (DEF-14).
abstract interface class QuranDownloadRepository {
  /// « Wi-Fi only » preference (default on, PRD M11.2).
  bool get wifiOnly;
  Future<void> setWifiOnly(bool value);

  /// `{chapterId: size}` of the downloaded surahs of [reciterId].
  Future<Map<int, int>> downloadedFiles(int reciterId);
  Future<void> deleteLocal(int reciterId, int chapterId);
  Future<void> deleteAll(int reciterId);

  Future<DownloadStartResult> startBatch({
    required int reciterId,
    required List<FullSurahTrack> tracks,
    required bool wifiOnly,
    required Map<String, String> labels,
  });
  Future<void> pause();
  Future<void> resume();
  Future<void> cancel();

  /// One read of the native queue; the caller decides when to poll (DEF-15).
  Future<DownloadQueueState> readState();
}

class NativeQuranDownloadRepository implements QuranDownloadRepository {
  NativeQuranDownloadRepository(this._files, this._channel, this._prefs) {
    // Queue of the former Dart-side fallback, never read again.
    if (_prefs.containsKey(_legacyQueueKey)) {
      _prefs.delete(_legacyQueueKey).ignore();
    }
  }

  static const _wifiOnlyKey = 'full_surah_download_wifi_only';
  static const _legacyQueueKey = 'full_surah_download_queue_v1';

  final SurahAudioFiles _files;
  final QuranDownloadChannel _channel;
  final Box<String> _prefs;

  @override
  bool get wifiOnly => _prefs.get(_wifiOnlyKey) != 'false';

  @override
  Future<void> setWifiOnly(bool value) =>
      _prefs.put(_wifiOnlyKey, value.toString());

  @override
  Future<Map<int, int>> downloadedFiles(int reciterId) =>
      _files.downloadedFiles(reciterId);

  @override
  Future<void> deleteLocal(int reciterId, int chapterId) =>
      _files.delete(reciterId, chapterId);

  @override
  Future<void> deleteAll(int reciterId) => _files.deleteAll(reciterId);

  @override
  Future<DownloadStartResult> startBatch({
    required int reciterId,
    required List<FullSurahTrack> tracks,
    required bool wifiOnly,
    required Map<String, String> labels,
  }) async {
    final entries = [
      for (final track in tracks)
        if (track.isAvailable) downloadEntry(reciterId, track),
    ];
    if (entries.isEmpty || !_channel.isSupported) {
      return (
        outcome: DownloadStartOutcome.empty,
        requiredBytes: 0,
        availableBytes: 0,
      );
    }
    final raw = await _channel.start(
      entries: entries,
      wifiOnly: wifiOnly,
      labels: labels,
    );
    return downloadStartFromNative(raw);
  }

  @override
  Future<void> pause() async {
    if (_channel.isSupported) await _channel.pause();
  }

  @override
  Future<void> resume() async {
    if (_channel.isSupported) await _channel.resume();
  }

  @override
  Future<void> cancel() async {
    if (_channel.isSupported) await _channel.cancel();
  }

  @override
  Future<DownloadQueueState> readState() async {
    if (!_channel.isSupported) return DownloadQueueState(wifiOnly: wifiOnly);
    return downloadQueueFromNative(await _channel.state(), wifiOnly: wifiOnly);
  }
}

final quranDownloadRepositoryProvider = Provider<QuranDownloadRepository>(
  (ref) => NativeQuranDownloadRepository(
    ref.watch(surahAudioFilesProvider),
    const QuranDownloadChannel(),
    HiveService.quranCacheBox,
  ),
);
