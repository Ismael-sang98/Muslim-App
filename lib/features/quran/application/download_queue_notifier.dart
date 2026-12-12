import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/log/app_log.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/application/settings_notifier.dart';
import '../data/quran_download_repository.dart';
import '../domain/audio_catalog.dart';
import '../domain/download_queue.dart';
import '../domain/download_rules.dart';
import 'full_surah_audio_notifier.dart';

/// `{chapterId: size}` of the surahs of a reciter downloaded on the device.
final downloadedSurahsProvider = FutureProvider.autoDispose
    .family<Map<int, int>, int>(
      (ref, reciterId) =>
          ref.watch(quranDownloadRepositoryProvider).downloadedFiles(reciterId),
    );

final downloadQueueProvider =
    NotifierProvider<DownloadQueueNotifier, DownloadQueueState>(
      DownloadQueueNotifier.new,
    );

/// The offline-download queue (PRD M11). Polls the native queue every
/// 700 ms only while a downloads screen is mounted or the queue is active
/// (DEF-15); every download goes through the native queue, so a surah is
/// never written twice and « Wi-Fi only » always applies (DEF-14).
class DownloadQueueNotifier extends Notifier<DownloadQueueState> {
  static const _log = 'DownloadQueue';

  Timer? _poll;
  int _screens = 0;
  int _lastCompleted = -1;
  bool _refreshing = false;

  /// Reciters whose files the queue writes: their lists refresh as it moves.
  final Set<int> _reciters = {};

  QuranDownloadRepository get _repository =>
      ref.read(quranDownloadRepositoryProvider);

  @override
  DownloadQueueState build() {
    ref.onDispose(() {
      _poll?.cancel();
      _poll = null;
    });
    final repository = ref.watch(quranDownloadRepositoryProvider);
    unawaited(Future<void>.microtask(refresh));
    return DownloadQueueState(wifiOnly: repository.wifiOnly);
  }

  /// Whether the 700 ms poll runs (DEF-15).
  bool get isPolling => _poll != null;

  /// A downloads screen appeared: follow the queue closely.
  void attachScreen() {
    _screens++;
    _syncPolling();
    unawaited(refresh());
  }

  void detachScreen() {
    if (_screens > 0) _screens--;
    _syncPolling();
  }

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final next = await _repository.readState();
      final finished = state.status.isActive && !next.status.isActive;
      if (next.completed != _lastCompleted || finished) {
        _lastCompleted = next.completed;
        for (final reciterId in _reciters) {
          ref.invalidate(downloadedSurahsProvider(reciterId));
        }
      }
      _reciters.addAll(next.pending.map((item) => item.reciterId));
      final merged = next.copyWith(
        requiredBytes: state.requiredBytes,
        availableBytes: state.availableBytes,
      );
      if (merged != state) state = merged;
    } on Exception catch (error) {
      // The native queue goes on by itself; the next poll retries.
      AppLog.w('Queue read failed: ${error.runtimeType}', name: _log);
    } finally {
      _refreshing = false;
      _syncPolling();
    }
  }

  /// Queues the available [tracks] of [reciterId] (PRD M11.4).
  Future<DownloadStartOutcome> start({
    required int reciterId,
    required List<FullSurahTrack> tracks,
  }) async {
    await refresh();
    // The native start replaces its queue: never drop one in progress.
    if (state.hasQueue) return DownloadStartOutcome.conflict;
    final available = tracks.where((track) => track.isAvailable).toList();
    if (available.isEmpty) return DownloadStartOutcome.empty;
    final result = await _repository.startBatch(
      reciterId: reciterId,
      tracks: available,
      wifiOnly: state.wifiOnly,
      labels: _labels(),
    );
    if (result.outcome == DownloadStartOutcome.insufficientStorage) {
      state = state.copyWith(
        requiredBytes: result.requiredBytes,
        availableBytes: result.availableBytes,
      );
      return result.outcome;
    }
    _reciters.add(reciterId);
    await refresh();
    return result.outcome;
  }

  Future<void> pause() => _then(_repository.pause);
  Future<void> resume() => _then(_repository.resume);
  Future<void> cancel() => _then(_repository.cancel);

  /// Changing the network rule is refused while a queue runs.
  Future<void> setWifiOnly(bool value) async {
    if (state.hasQueue) return;
    await _repository.setWifiOnly(value);
    state = state.copyWith(wifiOnly: value);
  }

  /// Deletes a downloaded surah unless the queue still holds it — its
  /// `.part` would vanish under the worker (DEF-14).
  Future<DownloadDeleteOutcome> deleteSurah(
    int reciterId,
    int chapterId,
  ) async {
    if (state.holds(reciterId, chapterId)) {
      return DownloadDeleteOutcome.conflict;
    }
    final audio = ref.read(fullSurahAudioProvider);
    if (audio.reciterId == reciterId && audio.chapterId == chapterId) {
      await ref.read(fullSurahAudioProvider.notifier).stop();
    }
    await _repository.deleteLocal(reciterId, chapterId);
    ref.invalidate(downloadedSurahsProvider(reciterId));
    return DownloadDeleteOutcome.deleted;
  }

  /// Deletes every downloaded surah of [reciterId]; refused while a queue
  /// exists (its partial files would go too).
  Future<DownloadDeleteOutcome> deleteAll(int reciterId) async {
    if (state.hasQueue) return DownloadDeleteOutcome.conflict;
    if (ref.read(fullSurahAudioProvider).reciterId == reciterId) {
      await ref.read(fullSurahAudioProvider.notifier).stop();
    }
    await _repository.deleteAll(reciterId);
    ref.invalidate(downloadedSurahsProvider(reciterId));
    return DownloadDeleteOutcome.deleted;
  }

  Future<void> _then(Future<void> Function() action) async {
    try {
      await action();
    } on Exception catch (error) {
      AppLog.w('Queue action failed: ${error.runtimeType}', name: _log);
    }
    await refresh();
  }

  void _syncPolling() {
    final wanted = _screens > 0 || state.status.isActive;
    if (wanted && _poll == null) {
      _poll = Timer.periodic(downloadPollInterval, (_) => unawaited(refresh()));
    } else if (!wanted && _poll != null) {
      _poll!.cancel();
      _poll = null;
    }
  }

  /// Notification texts, in the app language (no `BuildContext` here).
  Map<String, String> _labels() {
    final language = ref.read(settingsProvider).language.name;
    final l10n = lookupAppLocalizations(Locale(language));
    return {
      'channel': l10n.quranDownloads,
      'channel_description': l10n.downloadNotificationChannelDescription,
      'title': l10n.quranDownloads,
      'pause': l10n.pauseDownloads,
      'resume': l10n.resumeDownloads,
      'cancel': l10n.cancel,
      'waiting': l10n.waitingForWifi,
      'paused': l10n.downloadQueuePaused,
      'error': l10n.downloadPausedAfterError,
      'complete': l10n.downloadsCompletedNotification,
    };
  }
}
