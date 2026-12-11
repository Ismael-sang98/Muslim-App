import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/api/quran_api_service.dart';
import '../../core/audio/background_quran_download_service.dart';
import '../../core/audio/full_surah_download_service.dart';
import '../../core/audio/full_surah_resume_data.dart';
import '../../core/audio/quran_audio_handler.dart';
import '../../core/hive/hive_service.dart';
import '../../l10n/app_localizations.dart';
import 'quran_provider.dart';

class FullSurahTrack {
  final int chapterId;
  final String name;
  final String arabicName;
  final String? url;
  final int fileSize;
  final String format;

  const FullSurahTrack({
    required this.chapterId,
    required this.name,
    required this.arabicName,
    required this.url,
    required this.fileSize,
    required this.format,
  });

  bool get isAvailable => url != null && url!.isNotEmpty;
}

class FullSurahDownloadKey {
  final int reciterId;
  final int chapterId;

  const FullSurahDownloadKey({
    required this.reciterId,
    required this.chapterId,
  });

  @override
  bool operator ==(Object other) =>
      other is FullSurahDownloadKey &&
      other.reciterId == reciterId &&
      other.chapterId == chapterId;

  @override
  int get hashCode => Object.hash(reciterId, chapterId);
}

enum SurahDownloadPhase { downloading, failed }

class SurahDownloadProgress {
  final SurahDownloadPhase phase;
  final double progress;

  const SurahDownloadProgress({required this.phase, this.progress = 0});
}

enum SurahDownloadOutcome { downloaded, cancelled, failed }

final fullSurahDownloadServiceProvider = Provider<FullSurahDownloadService>(
  (_) => FullSurahDownloadService(),
);

final backgroundQuranDownloadServiceProvider =
    Provider<BackgroundQuranDownloadService>(
      (_) => BackgroundQuranDownloadService(),
    );

final downloadedSurahPathProvider = FutureProvider.autoDispose
    .family<String?, FullSurahDownloadKey>((ref, key) {
      return ref
          .read(fullSurahDownloadServiceProvider)
          .downloadedPath(reciterId: key.reciterId, chapterId: key.chapterId);
    });

final downloadedSurahsProvider = FutureProvider.autoDispose
    .family<Map<int, int>, int>((ref, reciterId) {
      return ref
          .read(fullSurahDownloadServiceProvider)
          .downloadedFiles(reciterId: reciterId);
    });

class FullSurahDownloadController
    extends StateNotifier<Map<FullSurahDownloadKey, SurahDownloadProgress>> {
  final FullSurahDownloadService _service;
  final Map<FullSurahDownloadKey, CancelToken> _cancelTokens = {};

  FullSurahDownloadController(this._service) : super(const {});

  Future<SurahDownloadOutcome> download({
    required FullSurahDownloadKey key,
    required FullSurahTrack track,
  }) async {
    if (!track.isAvailable || _cancelTokens.containsKey(key)) {
      return SurahDownloadOutcome.failed;
    }

    final cancelToken = CancelToken();
    _cancelTokens[key] = cancelToken;
    _setProgress(
      key,
      const SurahDownloadProgress(phase: SurahDownloadPhase.downloading),
    );

    try {
      await _service.download(
        reciterId: key.reciterId,
        chapterId: key.chapterId,
        url: track.url!,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          if (!mounted || cancelToken.isCancelled) return;
          final knownTotal = total > 0 ? total : track.fileSize;
          final progress = knownTotal > 0
              ? (received / knownTotal).clamp(0.0, 1.0)
              : 0.0;
          _setProgress(
            key,
            SurahDownloadProgress(
              phase: SurahDownloadPhase.downloading,
              progress: progress,
            ),
          );
        },
      );
      _removeProgress(key);
      return SurahDownloadOutcome.downloaded;
    } on DioException catch (error) {
      if (CancelToken.isCancel(error)) {
        _removeProgress(key);
        return SurahDownloadOutcome.cancelled;
      }
      _setProgress(
        key,
        const SurahDownloadProgress(phase: SurahDownloadPhase.failed),
      );
      return SurahDownloadOutcome.failed;
    } catch (_) {
      _setProgress(
        key,
        const SurahDownloadProgress(phase: SurahDownloadPhase.failed),
      );
      return SurahDownloadOutcome.failed;
    } finally {
      _cancelTokens.remove(key);
    }
  }

  void cancel(FullSurahDownloadKey key) {
    _cancelTokens[key]?.cancel('Download cancelled');
    _removeProgress(key);
  }

  Future<void> delete(FullSurahDownloadKey key) async {
    cancel(key);
    await _service.delete(reciterId: key.reciterId, chapterId: key.chapterId);
  }

  void _setProgress(FullSurahDownloadKey key, SurahDownloadProgress progress) {
    if (!mounted) return;
    state = {...state, key: progress};
  }

  void _removeProgress(FullSurahDownloadKey key) {
    if (!mounted || !state.containsKey(key)) return;
    state = {...state}..remove(key);
  }

  @override
  void dispose() {
    for (final token in _cancelTokens.values) {
      token.cancel('Download controller disposed');
    }
    super.dispose();
  }
}

final fullSurahDownloadProvider =
    StateNotifierProvider<
      FullSurahDownloadController,
      Map<FullSurahDownloadKey, SurahDownloadProgress>
    >((ref) {
      return FullSurahDownloadController(
        ref.read(fullSurahDownloadServiceProvider),
      );
    });

class BatchDownloadItem {
  final FullSurahDownloadKey key;
  final FullSurahTrack track;

  const BatchDownloadItem({required this.key, required this.track});

  Map<String, dynamic> toJson() => {
    'reciter_id': key.reciterId,
    'chapter_id': track.chapterId,
    'name': track.name,
    'arabic_name': track.arabicName,
    'url': track.url,
    'file_size': track.fileSize,
    'format': track.format,
  };

  static BatchDownloadItem? fromJson(Map<String, dynamic> json) {
    final reciterId = (json['reciter_id'] as num?)?.toInt();
    final chapterId = (json['chapter_id'] as num?)?.toInt();
    final url = json['url'] as String?;
    if (reciterId == null || chapterId == null || url == null || url.isEmpty) {
      return null;
    }
    return BatchDownloadItem(
      key: FullSurahDownloadKey(reciterId: reciterId, chapterId: chapterId),
      track: FullSurahTrack(
        chapterId: chapterId,
        name: json['name'] as String? ?? 'Quran $chapterId',
        arabicName: json['arabic_name'] as String? ?? '',
        url: url,
        fileSize: (json['file_size'] as num?)?.toInt() ?? 0,
        format: json['format'] as String? ?? 'mp3',
      ),
    );
  }
}

class BatchDownloadState {
  final List<BatchDownloadItem> pending;
  final BatchDownloadItem? current;
  final int totalCount;
  final int completedCount;
  final bool isRunning;
  final bool isPaused;
  final bool waitingForWifi;
  final bool hasError;
  final bool isComplete;
  final bool wifiOnly;
  final double currentProgress;
  final int requiredBytes;
  final int availableBytes;

  const BatchDownloadState({
    this.pending = const [],
    this.current,
    this.totalCount = 0,
    this.completedCount = 0,
    this.isRunning = false,
    this.isPaused = false,
    this.waitingForWifi = false,
    this.hasError = false,
    this.isComplete = false,
    this.wifiOnly = true,
    this.currentProgress = 0,
    this.requiredBytes = 0,
    this.availableBytes = 0,
  });

  bool get hasQueue => pending.isNotEmpty;

  BatchDownloadState copyWith({
    List<BatchDownloadItem>? pending,
    BatchDownloadItem? current,
    bool clearCurrent = false,
    int? totalCount,
    int? completedCount,
    bool? isRunning,
    bool? isPaused,
    bool? waitingForWifi,
    bool? hasError,
    bool? isComplete,
    bool? wifiOnly,
    double? currentProgress,
    int? requiredBytes,
    int? availableBytes,
  }) {
    return BatchDownloadState(
      pending: pending ?? this.pending,
      current: clearCurrent ? null : current ?? this.current,
      totalCount: totalCount ?? this.totalCount,
      completedCount: completedCount ?? this.completedCount,
      isRunning: isRunning ?? this.isRunning,
      isPaused: isPaused ?? this.isPaused,
      waitingForWifi: waitingForWifi ?? this.waitingForWifi,
      hasError: hasError ?? this.hasError,
      isComplete: isComplete ?? this.isComplete,
      wifiOnly: wifiOnly ?? this.wifiOnly,
      currentProgress: currentProgress ?? this.currentProgress,
      requiredBytes: requiredBytes ?? this.requiredBytes,
      availableBytes: availableBytes ?? this.availableBytes,
    );
  }
}

enum BatchDownloadStartOutcome { started, noWifi, insufficientStorage, empty }

class FullSurahBatchDownloadController
    extends StateNotifier<BatchDownloadState> {
  static const _queueCacheKey = 'full_surah_download_queue_v1';
  static const _wifiOnlyCacheKey = 'full_surah_download_wifi_only';

  final Ref _ref;
  final FullSurahDownloadController _downloads;
  final BackgroundQuranDownloadService _backgroundDownloads;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _nativePollTimer;
  final Set<int> _nativeReciterIds = {};
  final Set<FullSurahDownloadKey> _nativeDownloadKeys = {};
  int _lastNativeCompleted = -1;
  bool _processing = false;
  int _generation = 0;

  FullSurahBatchDownloadController(
    this._ref,
    this._downloads,
    this._backgroundDownloads,
  ) : super(_loadState(_backgroundDownloads.isSupported)) {
    if (_backgroundDownloads.isSupported) {
      unawaited(HiveService.quranCacheBox.delete(_queueCacheKey));
      _nativePollTimer = Timer.periodic(
        const Duration(milliseconds: 700),
        (_) => unawaited(_syncNativeState()),
      );
      unawaited(_syncNativeState());
    } else {
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
        _handleConnectivityChange,
      );
      if (state.hasQueue) {
        state = state.copyWith(isPaused: false, isRunning: false);
        unawaited(Future<void>.microtask(_processQueue));
      }
    }
  }

  static BatchDownloadState _loadState(bool nativeBackgroundSupported) {
    final box = HiveService.quranCacheBox;
    final wifiOnly = box.get(_wifiOnlyCacheKey) != 'false';
    if (nativeBackgroundSupported) {
      return BatchDownloadState(wifiOnly: wifiOnly);
    }
    final raw = box.get(_queueCacheKey);
    if (raw == null) return BatchDownloadState(wifiOnly: wifiOnly);
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return BatchDownloadState(wifiOnly: wifiOnly);
      final pendingJson = json['pending'];
      final pending = pendingJson is List
          ? pendingJson
                .whereType<Map<Object?, Object?>>()
                .map(
                  (item) => BatchDownloadItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .whereType<BatchDownloadItem>()
                .toList()
          : <BatchDownloadItem>[];
      if (pending.isEmpty) return BatchDownloadState(wifiOnly: wifiOnly);
      return BatchDownloadState(
        pending: pending,
        totalCount: (json['total_count'] as num?)?.toInt() ?? pending.length,
        completedCount: (json['completed_count'] as num?)?.toInt() ?? 0,
        isPaused: true,
        wifiOnly: wifiOnly,
      );
    } catch (_) {
      return BatchDownloadState(wifiOnly: wifiOnly);
    }
  }

  Future<void> setWifiOnly(bool value) async {
    state = state.copyWith(wifiOnly: value, waitingForWifi: false);
    await HiveService.quranCacheBox.put(_wifiOnlyCacheKey, value.toString());
    await _persistQueue();
  }

  Future<BatchDownloadStartOutcome> start({
    required int reciterId,
    required Iterable<FullSurahTrack> tracks,
  }) async {
    final items = tracks
        .where((track) => track.isAvailable)
        .map(
          (track) => BatchDownloadItem(
            key: FullSurahDownloadKey(
              reciterId: reciterId,
              chapterId: track.chapterId,
            ),
            track: track,
          ),
        )
        .toList();
    if (items.isEmpty) return BatchDownloadStartOutcome.empty;
    if (_backgroundDownloads.isSupported) {
      _nativeReciterIds.add(reciterId);
      _nativeDownloadKeys.addAll(items.map((item) => item.key));
      final result = await _backgroundDownloads.start(
        entries: items.map((item) => item.toJson()).toList(),
        wifiOnly: state.wifiOnly,
        labels: _notificationLabels(),
      );
      final nativeStatus = result['status'] as String? ?? 'empty';
      if (nativeStatus == 'insufficient_storage') {
        state = state.copyWith(
          requiredBytes: (result['required_bytes'] as num?)?.toInt() ?? 0,
          availableBytes: (result['available_bytes'] as num?)?.toInt() ?? 0,
        );
        return BatchDownloadStartOutcome.insufficientStorage;
      }
      if (nativeStatus == 'empty') return BatchDownloadStartOutcome.empty;
      state = BatchDownloadState(
        pending: items,
        totalCount: items.length,
        isRunning: nativeStatus != 'waiting_wifi',
        isPaused: false,
        waitingForWifi: nativeStatus == 'waiting_wifi',
        wifiOnly: state.wifiOnly,
      );
      unawaited(_syncNativeState());
      return BatchDownloadStartOutcome.started;
    }
    if (state.wifiOnly && !await _hasAllowedConnection()) {
      return BatchDownloadStartOutcome.noWifi;
    }

    _generation++;
    state = BatchDownloadState(
      pending: items,
      totalCount: items.length,
      isRunning: true,
      wifiOnly: state.wifiOnly,
    );
    await _persistQueue();
    unawaited(Future<void>.microtask(_processQueue));
    return BatchDownloadStartOutcome.started;
  }

  Future<BatchDownloadStartOutcome> resume() async {
    if (!state.hasQueue) return BatchDownloadStartOutcome.empty;
    if (_backgroundDownloads.isSupported) {
      await _backgroundDownloads.resume();
      await _syncNativeState();
      return BatchDownloadStartOutcome.started;
    }
    if (state.wifiOnly && !await _hasAllowedConnection()) {
      state = state.copyWith(
        isRunning: false,
        isPaused: true,
        waitingForWifi: true,
      );
      return BatchDownloadStartOutcome.noWifi;
    }
    state = state.copyWith(
      isRunning: true,
      isPaused: false,
      waitingForWifi: false,
      hasError: false,
    );
    await _persistQueue();
    unawaited(Future<void>.microtask(_processQueue));
    return BatchDownloadStartOutcome.started;
  }

  Future<void> pause() async {
    if (!state.hasQueue) return;
    if (_backgroundDownloads.isSupported) {
      await _backgroundDownloads.pause();
      await _syncNativeState();
      return;
    }
    state = state.copyWith(isRunning: false, isPaused: true);
    final current = state.current;
    if (current != null) _downloads.cancel(current.key);
    await _persistQueue();
  }

  Future<void> cancelAll() async {
    if (_backgroundDownloads.isSupported) {
      await _backgroundDownloads.cancel();
      state = BatchDownloadState(wifiOnly: state.wifiOnly);
      return;
    }
    _generation++;
    final current = state.current;
    if (current != null) _downloads.cancel(current.key);
    state = BatchDownloadState(wifiOnly: state.wifiOnly);
    await HiveService.quranCacheBox.delete(_queueCacheKey);
  }

  Future<void> _processQueue() async {
    if (_processing || !state.hasQueue || state.isPaused) return;
    _processing = true;
    final generation = _generation;
    try {
      while (mounted &&
          generation == _generation &&
          state.hasQueue &&
          !state.isPaused) {
        if (state.wifiOnly && !await _hasAllowedConnection()) {
          state = state.copyWith(
            isRunning: false,
            isPaused: true,
            waitingForWifi: true,
            clearCurrent: true,
          );
          await _persistQueue();
          return;
        }

        final item = state.pending.first;
        state = state.copyWith(
          current: item,
          isRunning: true,
          waitingForWifi: false,
          hasError: false,
        );
        final outcome = await _downloads.download(
          key: item.key,
          track: item.track,
        );
        if (!mounted || generation != _generation || state.isPaused) return;

        if (outcome != SurahDownloadOutcome.downloaded) {
          state = state.copyWith(
            isRunning: false,
            isPaused: true,
            hasError: outcome == SurahDownloadOutcome.failed,
            clearCurrent: true,
          );
          await _persistQueue();
          return;
        }

        final remaining = state.pending.skip(1).toList();
        state = state.copyWith(
          pending: remaining,
          completedCount: state.completedCount + 1,
          clearCurrent: true,
        );
        _ref.invalidate(downloadedSurahPathProvider(item.key));
        _ref.invalidate(downloadedSurahsProvider(item.key.reciterId));
        await _persistQueue();
      }

      if (mounted && generation == _generation && !state.hasQueue) {
        state = state.copyWith(
          isRunning: false,
          isPaused: false,
          isComplete: true,
          clearCurrent: true,
        );
        await HiveService.quranCacheBox.delete(_queueCacheKey);
      }
    } finally {
      _processing = false;
      if (mounted && state.hasQueue && state.isRunning && !state.isPaused) {
        unawaited(Future<void>.microtask(_processQueue));
      }
    }
  }

  Future<void> _syncNativeState() async {
    if (!_backgroundDownloads.isSupported || !mounted) return;
    try {
      final native = await _backgroundDownloads.state();
      if (!mounted) return;
      final status = native['status'] as String? ?? 'idle';
      final rawQueue = native['queue'];
      final pending = rawQueue is List
          ? rawQueue
                .whereType<Map<Object?, Object?>>()
                .map(
                  (item) => BatchDownloadItem.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .whereType<BatchDownloadItem>()
                .toList()
          : <BatchDownloadItem>[];
      for (final item in pending) {
        _nativeReciterIds.add(item.key.reciterId);
        _nativeDownloadKeys.add(item.key);
      }
      final completed = (native['completed'] as num?)?.toInt() ?? 0;
      if (completed != _lastNativeCompleted) {
        _lastNativeCompleted = completed;
        for (final reciterId in _nativeReciterIds) {
          _ref.invalidate(downloadedSurahsProvider(reciterId));
        }
        for (final key in _nativeDownloadKeys) {
          _ref.invalidate(downloadedSurahPathProvider(key));
        }
      }
      final currentChapter = (native['current_chapter'] as num?)?.toInt() ?? 0;
      BatchDownloadItem? current;
      if (currentChapter > 0) {
        for (final item in pending) {
          if (item.track.chapterId == currentChapter) {
            current = item;
            break;
          }
        }
      }
      final wifiOnly = native['wifi_only'] as bool? ?? state.wifiOnly;
      if (status == 'idle') {
        state = BatchDownloadState(wifiOnly: wifiOnly);
        return;
      }
      state = BatchDownloadState(
        pending: pending,
        current: current,
        totalCount: (native['total'] as num?)?.toInt() ?? 0,
        completedCount: completed,
        isRunning: status == 'running' || status == 'queued',
        isPaused: status == 'paused' || status == 'error',
        waitingForWifi: status == 'waiting_wifi',
        hasError: status == 'error',
        isComplete: status == 'complete',
        wifiOnly: wifiOnly,
        currentProgress: (native['progress'] as num?)?.toDouble() ?? 0,
      );
    } catch (_) {
      // The native queue continues independently if Flutter is detached.
    }
  }

  Map<String, String> _notificationLabels() {
    final language = HiveService.getOrCreateSettings().langue;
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

  Future<bool> _hasAllowedConnection() async {
    final results = await Connectivity().checkConnectivity();
    return _isAllowedConnection(results);
  }

  bool _isAllowedConnection(List<ConnectivityResult> results) {
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    if (!mounted || !state.wifiOnly || !state.hasQueue) return;
    if (!_isAllowedConnection(results) && state.isRunning) {
      unawaited(_pauseForWifi());
    } else if (_isAllowedConnection(results) && state.waitingForWifi) {
      unawaited(resume());
    }
  }

  Future<void> _pauseForWifi() async {
    state = state.copyWith(
      isRunning: false,
      isPaused: true,
      waitingForWifi: true,
    );
    final current = state.current;
    if (current != null) _downloads.cancel(current.key);
    await _persistQueue();
  }

  Future<void> _persistQueue() async {
    if (!state.hasQueue) {
      await HiveService.quranCacheBox.delete(_queueCacheKey);
      return;
    }
    await HiveService.quranCacheBox.put(
      _queueCacheKey,
      jsonEncode({
        'pending': state.pending.map((item) => item.toJson()).toList(),
        'total_count': state.totalCount,
        'completed_count': state.completedCount,
      }),
    );
  }

  @override
  void dispose() {
    _nativePollTimer?.cancel();
    unawaited(_connectivitySubscription?.cancel());
    super.dispose();
  }
}

final fullSurahBatchDownloadProvider =
    StateNotifierProvider<FullSurahBatchDownloadController, BatchDownloadState>(
      (ref) {
        return FullSurahBatchDownloadController(
          ref,
          ref.read(fullSurahDownloadProvider.notifier),
          ref.read(backgroundQuranDownloadServiceProvider),
        );
      },
    );

class _SelectedChapterReciterNotifier extends StateNotifier<int?> {
  _SelectedChapterReciterNotifier() : super(_load());

  static int? _load() {
    final value = HiveService.quranCacheBox.get('selected_chapter_reciter');
    return value == null ? null : int.tryParse(value);
  }

  Future<void> select(int id) async {
    state = id;
    await HiveService.quranCacheBox.put(
      'selected_chapter_reciter',
      id.toString(),
    );
  }
}

final selectedChapterReciterProvider =
    StateNotifierProvider<_SelectedChapterReciterNotifier, int?>(
      (ref) => _SelectedChapterReciterNotifier(),
    );

final chapterRecitersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final language = ref.watch(selectedQuranLanguageProvider);
      final cacheKey = 'chapter_reciters_$language';
      try {
        final reciters = await ref
            .read(quranApiServiceProvider)
            .fetchChapterReciters(language: language);
        if (reciters.isNotEmpty) {
          await HiveService.quranCacheBox.put(cacheKey, jsonEncode(reciters));
        }
        return reciters;
      } catch (_) {
        final cached = _decodeMapList(HiveService.quranCacheBox.get(cacheKey));
        if (cached != null && cached.isNotEmpty) return cached;
        rethrow;
      }
    });

final fullSurahTracksProvider = FutureProvider.autoDispose
    .family<List<FullSurahTrack>, int>((ref, reciterId) async {
      final chapters = await ref.watch(chaptersProvider.future);
      final cacheKey = 'chapter_audio_files_$reciterId';
      List<Map<String, dynamic>> files;
      try {
        files = await ref
            .read(quranApiServiceProvider)
            .fetchChapterAudioFiles(reciterId);
        if (files.isNotEmpty) {
          await HiveService.quranCacheBox.put(cacheKey, jsonEncode(files));
        }
      } catch (_) {
        final cached = _decodeMapList(HiveService.quranCacheBox.get(cacheKey));
        if (cached == null || cached.isEmpty) rethrow;
        files = cached;
      }

      final filesByChapter = <int, Map<String, dynamic>>{};
      for (final file in files) {
        final chapterId = (file['chapter_id'] as num?)?.toInt();
        if (chapterId != null && chapterId >= 1 && chapterId <= 114) {
          filesByChapter[chapterId] = file;
        }
      }

      return chapters.map((chapter) {
        final chapterId = chapter['id'] as int;
        final file = filesByChapter[chapterId];
        return FullSurahTrack(
          chapterId: chapterId,
          name: chapter['name_simple'] as String? ?? 'Quran $chapterId',
          arabicName: chapter['name_arabic'] as String? ?? '',
          url: file?['audio_url'] as String?,
          fileSize: (file?['file_size'] as num?)?.toInt() ?? 0,
          format: file?['format'] as String? ?? 'mp3',
        );
      }).toList();
    });

class FullSurahResumeNotifier extends StateNotifier<FullSurahResumeData?> {
  static const _cacheKey = 'full_surah_last_listening_v1';

  FullSurahResumeNotifier()
    : super(
        FullSurahResumeData.decode(HiveService.quranCacheBox.get(_cacheKey)),
      );

  Future<void> saveTrack({
    required int reciterId,
    required int chapterId,
    required String surahName,
    required String reciterName,
    required Duration position,
    required Duration? duration,
  }) async {
    final safeDuration = duration == null || duration.isNegative
        ? Duration.zero
        : duration;
    final rawPosition = position.isNegative ? Duration.zero : position;
    final safePosition =
        safeDuration > Duration.zero && rawPosition > safeDuration
        ? safeDuration
        : rawPosition;
    final bookmark = FullSurahResumeData(
      reciterId: reciterId,
      chapterId: chapterId,
      surahName: surahName,
      reciterName: reciterName,
      positionMilliseconds: safePosition.inMilliseconds,
      durationMilliseconds: safeDuration.inMilliseconds,
      updatedAtMilliseconds: DateTime.now().millisecondsSinceEpoch,
    );
    state = bookmark;
    try {
      await HiveService.quranCacheBox.put(_cacheKey, bookmark.encode());
    } catch (_) {
      // Playback must remain usable even if the bookmark cannot be persisted.
    }
  }

  Future<void> savePosition({
    required int reciterId,
    required int chapterId,
    required Duration position,
    required Duration? duration,
  }) async {
    final current = state;
    if (current == null ||
        current.reciterId != reciterId ||
        current.chapterId != chapterId) {
      return;
    }
    final bookmark = current.copyWithPosition(
      position: position,
      duration: duration,
    );
    state = bookmark;
    try {
      await HiveService.quranCacheBox.put(_cacheKey, bookmark.encode());
    } catch (_) {
      // Keep the in-memory bookmark and retry on the next periodic save.
    }
  }
}

final fullSurahResumeProvider =
    StateNotifierProvider<FullSurahResumeNotifier, FullSurahResumeData?>(
      (ref) => FullSurahResumeNotifier(),
    );

class FullSurahAudioState {
  final int? chapterId;
  final String surahName;
  final int? reciterId;
  final String reciterName;
  final bool isPlaying;
  final bool isLoading;
  final List<FullSurahTrack> tracks;

  const FullSurahAudioState({
    this.chapterId,
    this.surahName = '',
    this.reciterId,
    this.reciterName = '',
    this.isPlaying = false,
    this.isLoading = false,
    this.tracks = const [],
  });

  bool get isActive => chapterId != null;

  FullSurahAudioState copyWith({
    int? chapterId,
    String? surahName,
    int? reciterId,
    String? reciterName,
    bool? isPlaying,
    bool? isLoading,
    List<FullSurahTrack>? tracks,
  }) {
    return FullSurahAudioState(
      chapterId: chapterId ?? this.chapterId,
      surahName: surahName ?? this.surahName,
      reciterId: reciterId ?? this.reciterId,
      reciterName: reciterName ?? this.reciterName,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      tracks: tracks ?? this.tracks,
    );
  }
}

class FullSurahAudioNotifier extends StateNotifier<FullSurahAudioState> {
  final QuranAudioHandler _handler;
  final FullSurahDownloadService _downloadService;
  final FullSurahResumeNotifier _resume;
  late final StreamSubscription<PlayerState> _playerStateSubscription;
  late final StreamSubscription<PlaybackEvent> _playbackEventSubscription;
  late final Timer _bookmarkTimer;
  bool _isBusy = false;

  FullSurahAudioNotifier(this._handler, this._downloadService, this._resume)
    : super(const FullSurahAudioState()) {
    _playerStateSubscription = _handler.playerStateStream.listen((playerState) {
      if (!mounted || !state.isActive) return;
      if (playerState.processingState == ProcessingState.completed &&
          !_isBusy) {
        unawaited(playNext());
      }
      state = state.copyWith(
        isPlaying: playerState.playing,
        isLoading:
            playerState.processingState == ProcessingState.loading ||
            playerState.processingState == ProcessingState.buffering,
      );
    });
    _playbackEventSubscription = _handler.playbackEventStream.listen(
      (_) {},
      onError: (Object _, StackTrace _) {
        _isBusy = false;
        if (mounted && state.isActive) {
          state = state.copyWith(isLoading: false, isPlaying: false);
        }
      },
    );
    _bookmarkTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(_persistCurrentPosition()),
    );
  }

  Future<void> playTrack({
    required FullSurahTrack track,
    required List<FullSurahTrack> tracks,
    required int reciterId,
    required String reciterName,
    Duration initialPosition = Duration.zero,
  }) async {
    if (_isBusy) return;
    _isBusy = true;
    String? source;
    try {
      final localPath = await _downloadService.downloadedPath(
        reciterId: reciterId,
        chapterId: track.chapterId,
      );
      source = localPath == null ? track.url : Uri.file(localPath).toString();
    } catch (_) {
      source = track.url;
    }
    if (source == null || source.isEmpty) {
      _isBusy = false;
      return;
    }
    _activateHandlerControls();
    state = state.copyWith(
      chapterId: track.chapterId,
      surahName: track.name,
      reciterId: reciterId,
      reciterName: reciterName,
      tracks: tracks,
      isLoading: true,
      isPlaying: false,
    );
    try {
      await _handler.loadAndPlaySurah(
        url: source,
        chapterId: track.chapterId,
        surahName: track.name,
        reciterName: reciterName,
        initialPosition: initialPosition,
      );
      await _resume.saveTrack(
        reciterId: reciterId,
        chapterId: track.chapterId,
        surahName: track.name,
        reciterName: reciterName,
        position: _handler.currentPosition,
        duration: _handler.currentDuration,
      );
      _isBusy = false;
      if (mounted) {
        state = state.copyWith(isLoading: false, isPlaying: true);
      }
    } catch (_) {
      _isBusy = false;
      try {
        await _handler.stop();
      } catch (_) {
        // The state below still removes the failed player from the UI.
      }
      if (mounted) {
        state = const FullSurahAudioState();
      }
    }
  }

  Future<void> togglePause() async {
    state.isPlaying ? await _handler.pause() : await _handler.play();
    await _persistCurrentPosition();
  }

  Future<void> seek(Duration position) async {
    await _handler.seek(position);
    await _persistCurrentPosition();
  }

  Future<void> playNext() => _moveToAvailableTrack(1);

  Future<void> playPrevious() => _moveToAvailableTrack(-1);

  Future<void> _moveToAvailableTrack(int direction) async {
    if (_isBusy || !state.isActive) return;
    var index = state.tracks.indexWhere(
      (track) => track.chapterId == state.chapterId,
    );
    while (true) {
      index += direction;
      if (index < 0 || index >= state.tracks.length) {
        if (direction > 0) await stop();
        return;
      }
      final track = state.tracks[index];
      if (!track.isAvailable) {
        final localPath = await _downloadService.downloadedPath(
          reciterId: state.reciterId!,
          chapterId: track.chapterId,
        );
        if (localPath == null) continue;
      }
      await playTrack(
        track: track,
        tracks: state.tracks,
        reciterId: state.reciterId!,
        reciterName: state.reciterName,
      );
      return;
    }
  }

  Future<void> stop() async {
    if (!state.isActive) return;
    await _persistCurrentPosition();
    _isBusy = false;
    await _handler.stop();
  }

  Future<void> _persistCurrentPosition() async {
    final reciterId = state.reciterId;
    final chapterId = state.chapterId;
    if (_isBusy || reciterId == null || chapterId == null) return;
    await _resume.savePosition(
      reciterId: reciterId,
      chapterId: chapterId,
      position: _handler.currentPosition,
      duration: _handler.currentDuration,
    );
  }

  void _activateHandlerControls() {
    _handler.setControlCallbacks(
      onNext: playNext,
      onPrevious: playPrevious,
      onStop: _clearState,
    );
  }

  void _clearState() {
    if (mounted) state = const FullSurahAudioState();
  }

  @override
  void dispose() {
    _bookmarkTimer.cancel();
    unawaited(_persistCurrentPosition());
    unawaited(_playerStateSubscription.cancel());
    unawaited(_playbackEventSubscription.cancel());
    super.dispose();
  }
}

final fullSurahAudioProvider =
    StateNotifierProvider<FullSurahAudioNotifier, FullSurahAudioState>(
      (ref) => FullSurahAudioNotifier(
        quranAudioHandler,
        ref.read(fullSurahDownloadServiceProvider),
        ref.read(fullSurahResumeProvider.notifier),
      ),
    );

String chapterReciterName(Map<String, dynamic> reciter) {
  final translatedName = reciter['translated_name'];
  if (translatedName is Map && translatedName['name'] is String) {
    return translatedName['name'] as String;
  }
  return reciter['name'] as String? ?? '';
}

List<Map<String, dynamic>>? _decodeMapList(String? value) {
  if (value == null) return null;
  try {
    final decoded = jsonDecode(value);
    if (decoded is! List) return null;
    return decoded
        .whereType<Map<Object?, Object?>>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  } catch (_) {
    return null;
  }
}
