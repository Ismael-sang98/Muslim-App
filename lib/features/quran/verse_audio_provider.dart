// Verse-by-verse audio (VerseAudioMode), moved unchanged from the former
// quran_provider.dart; rebuilt as VerseAudioNotifier in slice 8.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../core/api/quran_api_service.dart';
import '../../core/audio/quran_audio_handler.dart';
import '../../core/hive/hive_service.dart';
import 'data/quran_codec.dart';

// ── Reciter selection ─────────────────────────────────────────────────────────

class _ReciterNotifier extends StateNotifier<int> {
  _ReciterNotifier() : super(_load());

  static int _load() {
    final v = HiveService.quranCacheBox.get('selected_reciter');
    return v != null ? int.tryParse(v) ?? 7 : 7;
  }

  void select(int id) {
    state = id;
    unawaited(HiveService.quranCacheBox.put('selected_reciter', id.toString()));
  }
}

final selectedReciterProvider = StateNotifierProvider<_ReciterNotifier, int>(
  (ref) => _ReciterNotifier(),
);

final recitersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) async {
    return ref.read(quranApiServiceProvider).fetchReciters();
  },
);

// chapterAudioProvider prend (chapterId, reciterId) pour gérer plusieurs récitateurs
final chapterAudioProvider = FutureProvider.autoDispose
    .family<Map<String, String>, (int, int)>((ref, params) async {
      final (chapterId, reciterId) = params;
      return ref
          .read(quranApiServiceProvider)
          .fetchChapterAudio(chapterId, recitationId: reciterId);
    });

class AudioState {
  final String? currentVerseKey;
  final int? chapterId;
  final int reciterId;
  final String surahName;
  final bool isPlaying;
  final bool isLoading;
  final List<String> verseOrder;
  final Map<String, String> urls;

  const AudioState({
    this.currentVerseKey,
    this.chapterId,
    this.reciterId = 7,
    this.surahName = '',
    this.isPlaying = false,
    this.isLoading = false,
    this.verseOrder = const [],
    this.urls = const {},
  });

  bool get isActive => currentVerseKey != null;

  AudioState copyWith({
    String? currentVerseKey,
    int? chapterId,
    int? reciterId,
    String? surahName,
    bool? isPlaying,
    bool? isLoading,
    List<String>? verseOrder,
    Map<String, String>? urls,
    bool clearVerseKey = false,
  }) {
    return AudioState(
      currentVerseKey: clearVerseKey
          ? null
          : (currentVerseKey ?? this.currentVerseKey),
      chapterId: chapterId ?? this.chapterId,
      reciterId: reciterId ?? this.reciterId,
      surahName: surahName ?? this.surahName,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      verseOrder: verseOrder ?? this.verseOrder,
      urls: urls ?? this.urls,
    );
  }
}

class AudioNotifier extends StateNotifier<AudioState> {
  final QuranApiService _api;
  final QuranAudioHandler _handler;
  late final StreamSubscription<PlayerState> _playerStateSubscription;
  late final StreamSubscription<PlaybackEvent> _playbackEventSubscription;
  bool _isBusy = false;

  AudioNotifier(this._api, this._handler) : super(const AudioState()) {
    _activateHandlerControls();

    _playerStateSubscription = _handler.playerStateStream.listen((ps) {
      if (!mounted) return;
      // Advance only on natural completion, never while loading a new source.
      if (state.isActive &&
          ps.processingState == ProcessingState.completed &&
          !_isBusy) {
        unawaited(_advance());
      }
      state = state.copyWith(
        isPlaying: ps.playing,
        isLoading:
            ps.processingState == ProcessingState.loading ||
            ps.processingState == ProcessingState.buffering,
      );
    });
    // On error: stop cleanly so the user can tap again — don't auto-skip.
    _playbackEventSubscription = _handler.playbackEventStream.listen(
      (_) {},
      onError: (Object e, StackTrace _) {
        _isBusy = false;
        if (mounted) state = state.copyWith(isLoading: false, isPlaying: false);
      },
    );
  }

  Future<void> playChapter({
    required String startVerseKey,
    required int chapterId,
    required int reciterId,
    required String surahName,
    required Map<String, String> urls,
    required List<String> verseOrder,
  }) async {
    if (_isBusy) return;
    await _playVerse(
      verseKey: startVerseKey,
      chapterId: chapterId,
      reciterId: reciterId,
      surahName: surahName,
      urls: urls,
      verseOrder: verseOrder,
    );
  }

  Future<void> _playVerse({
    required String verseKey,
    required int chapterId,
    required int reciterId,
    required String surahName,
    required Map<String, String> urls,
    required List<String> verseOrder,
  }) async {
    if (_isBusy) return;
    _isBusy = true;
    _activateHandlerControls();

    state = state.copyWith(
      currentVerseKey: verseKey,
      chapterId: chapterId,
      reciterId: reciterId,
      surahName: surahName,
      urls: urls,
      verseOrder: verseOrder,
      isLoading: true,
      isPlaying: false,
    );

    final url = urls[verseKey];
    if (url == null) {
      _isBusy = false;
      if (mounted) unawaited(_advance());
      return;
    }

    try {
      await _handler.loadAndPlayVerse(
        url: url,
        verseKey: verseKey,
        chapterId: chapterId,
        surahName: surahName,
      );
      if (!mounted) {
        _isBusy = false;
        return;
      }
      state = state.copyWith(isLoading: false, isPlaying: true);
      _isBusy = false;
    } catch (_) {
      _isBusy = false;
      if (mounted) state = state.copyWith(isLoading: false, isPlaying: false);
    }
  }

  Future<void> togglePause() async {
    state.isPlaying ? await _handler.pause() : await _handler.play();
  }

  Future<void> seek(Duration position) => _handler.seek(position);

  Future<void> playPrevious() async {
    if (_isBusy) return;
    final order = state.verseOrder;
    final idx = order.indexOf(state.currentVerseKey ?? '');
    if (idx <= 0) return;
    await _playVerse(
      verseKey: order[idx - 1],
      chapterId: state.chapterId ?? _chapterIdFromKey(order[idx - 1]),
      reciterId: state.reciterId,
      surahName: state.surahName,
      urls: state.urls,
      verseOrder: order,
    );
  }

  Future<void> playNext() async {
    if (_isBusy) return;
    await _advance();
  }

  Future<void> stop() async {
    if (!state.isActive) return;
    _isBusy = false;
    await _handler.stop();
  }

  Future<void> _advance() async {
    if (_isBusy) return;
    final order = state.verseOrder;
    final idx = order.indexOf(state.currentVerseKey ?? '');
    if (idx >= 0 && idx < order.length - 1) {
      await _playVerse(
        verseKey: order[idx + 1],
        chapterId: state.chapterId ?? _chapterIdFromKey(order[idx + 1]),
        reciterId: state.reciterId,
        surahName: state.surahName,
        urls: state.urls,
        verseOrder: order,
      );
      return;
    }

    final currentChapter =
        state.chapterId ?? _chapterIdFromKey(state.currentVerseKey ?? '114:1');
    if (currentChapter >= 114) {
      await stop();
      return;
    }

    // Load only the next surah. This keeps the verse/text synchronisation and
    // avoids holding the complete 6,236-item Quran queue in memory.
    _isBusy = true;
    state = state.copyWith(isLoading: true, isPlaying: false);
    try {
      final nextChapter = currentChapter + 1;
      final urls = await _api.fetchChapterAudio(
        nextChapter,
        recitationId: state.reciterId,
      );
      final verseOrder = _orderedVerseKeys(urls);
      if (verseOrder.isEmpty) throw StateError('No audio for chapter');
      _isBusy = false;
      if (!mounted) return;
      await _playVerse(
        verseKey: verseOrder.first,
        chapterId: nextChapter,
        reciterId: state.reciterId,
        surahName: _cachedSurahName(nextChapter),
        urls: urls,
        verseOrder: verseOrder,
      );
    } catch (_) {
      _isBusy = false;
      if (mounted) {
        state = state.copyWith(isLoading: false, isPlaying: false);
      }
    }
  }

  void _clearState() {
    if (mounted) state = const AudioState();
  }

  void _activateHandlerControls() {
    _handler.setControlCallbacks(
      onNext: playNext,
      onPrevious: playPrevious,
      onStop: _clearState,
    );
  }

  @override
  void dispose() {
    _handler.onSkipToNextRequested = null;
    _handler.onSkipToPreviousRequested = null;
    _handler.onStopRequested = null;
    unawaited(_playerStateSubscription.cancel());
    unawaited(_playbackEventSubscription.cancel());
    super.dispose();
  }
}

final audioProvider = StateNotifierProvider<AudioNotifier, AudioState>(
  (ref) => AudioNotifier(ref.read(quranApiServiceProvider), quranAudioHandler),
);

// Kept separate from AudioState so high-frequency progress updates rebuild
// only the compact player, not every visible verse audio button.
final audioPositionProvider = StreamProvider.autoDispose<Duration>(
  (ref) => quranAudioHandler.positionStream,
);

final audioDurationProvider = StreamProvider.autoDispose<Duration?>(
  (ref) => quranAudioHandler.durationStream,
);

int _chapterIdFromKey(String verseKey) =>
    int.tryParse(verseKey.split(':').first) ?? 1;

List<String> _orderedVerseKeys(Map<String, String> urls) {
  final keys = urls.keys.toList();
  keys.sort((a, b) {
    final aParts = a.split(':');
    final bParts = b.split(':');
    final chapterComparison = (int.tryParse(aParts.first) ?? 0).compareTo(
      int.tryParse(bParts.first) ?? 0,
    );
    if (chapterComparison != 0) return chapterComparison;
    return (int.tryParse(aParts.last) ?? 0).compareTo(
      int.tryParse(bParts.last) ?? 0,
    );
  });
  return keys;
}

String _cachedSurahName(int chapterId) {
  final chapters = QuranCodec.decodeList(
    HiveService.quranCacheBox.get('chapters'),
  );
  for (final chapter in chapters ?? const <Map<String, dynamic>>[]) {
    if (chapter['id'] == chapterId) {
      return chapter['name_simple'] as String? ?? 'Surah $chapterId';
    }
  }
  return 'Surah $chapterId';
}
