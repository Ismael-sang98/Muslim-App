import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/media_controls.dart';
import '../../../core/audio/quran_audio_handler.dart';
import '../../../core/audio/quran_audio_player.dart';
import '../../../core/log/app_log.dart';
import '../data/quran_audio_catalog_repository.dart';
import '../domain/audio_rules.dart';
import 'full_surah_audio_notifier.dart';
import 'quran_providers.dart';

/// State of the verse-by-verse mode (GLOSSARY `VerseAudioMode`).
class VerseAudioState {
  const VerseAudioState({
    this.currentVerseKey,
    this.chapterId,
    this.reciterId = defaultVerseReciterId,
    this.surahName = '',
    this.isPlaying = false,
    this.isLoading = false,
    this.verseOrder = const [],
    this.urls = const {},
  });

  final String? currentVerseKey;
  final int? chapterId;
  final int reciterId;
  final String surahName;
  final bool isPlaying;
  final bool isLoading;
  final List<String> verseOrder;
  final Map<String, String> urls;

  bool get isActive => currentVerseKey != null;

  /// Number of the verse being recited, 0 when idle.
  int get verseNumber => verseNumberOfVerseKey(currentVerseKey ?? '') ?? 0;

  VerseAudioState copyWith({bool? isPlaying, bool? isLoading}) =>
      VerseAudioState(
        currentVerseKey: currentVerseKey,
        chapterId: chapterId,
        reciterId: reciterId,
        surahName: surahName,
        isPlaying: isPlaying ?? this.isPlaying,
        isLoading: isLoading ?? this.isLoading,
        verseOrder: verseOrder,
        urls: urls,
      );
}

/// Verse mode (PRD M10.1): one verse after the other, then the next surah
/// (stop after 114); a verse without URL is skipped, a playback error
/// stops. Claims the media controls only when it starts playing (DEF-04).
class VerseAudioNotifier extends Notifier<VerseAudioState> {
  static const AudioPlaybackOwner _owner = AudioPlaybackOwner.verse;
  static const String _log = 'VerseAudio';

  late QuranAudioPlayer _player;
  bool _busy = false;

  @override
  VerseAudioState build() {
    _player = ref.watch(quranAudioPlayerProvider);
    final status = _player.statusStream.listen(_onStatus);
    final errors = _player.errorStream.listen((_) => _onError());
    ref.onDispose(() {
      unawaited(status.cancel());
      unawaited(errors.cancel());
      _player.releaseControls(_owner);
    });
    return const VerseAudioState();
  }

  bool get _owns => _player.controlsOwner == _owner;

  /// Starts at [startVerseKey]; stops the full-surah mode first (M10.3).
  Future<void> playChapter({
    required String startVerseKey,
    required int chapterId,
    required int reciterId,
    required String surahName,
    required Map<String, String> urls,
    required List<String> verseOrder,
  }) async {
    if (_busy) return;
    await ref.read(fullSurahAudioProvider.notifier).stop();
    _player.claimControls(
      _owner,
      MediaControlCallbacks(
        onNext: playNext,
        onPrevious: playPrevious,
        onStop: _clear,
      ),
    );
    await _playVerse(
      VerseAudioState(
        currentVerseKey: startVerseKey,
        chapterId: chapterId,
        reciterId: reciterId,
        surahName: surahName,
        urls: urls,
        verseOrder: verseOrder,
      ),
    );
  }

  Future<void> togglePause() async {
    if (!state.isActive) return;
    await (state.isPlaying ? _player.pause() : _player.play());
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> playPrevious() async {
    final index = state.verseOrder.indexOf(state.currentVerseKey ?? '');
    if (_busy || index <= 0) return;
    await _playVerse(_at(state.verseOrder[index - 1]));
  }

  Future<void> playNext() async {
    if (_busy || !state.isActive) return;
    await _advance();
  }

  Future<void> stop() async {
    if (!state.isActive) return;
    _busy = false;
    await _player.stop();
    _clear();
  }

  VerseAudioState _at(String verseKey) => VerseAudioState(
    currentVerseKey: verseKey,
    chapterId: state.chapterId,
    reciterId: state.reciterId,
    surahName: state.surahName,
    urls: state.urls,
    verseOrder: state.verseOrder,
  );

  Future<void> _playVerse(VerseAudioState target) async {
    _busy = true;
    state = target.copyWith(isLoading: true, isPlaying: false);
    final url = target.urls[target.currentVerseKey];
    if (url == null) {
      _busy = false;
      await _advance();
      return;
    }
    try {
      await _player.playVerse(
        url: url,
        verseKey: target.currentVerseKey!,
        chapterId: target.chapterId ?? 1,
        surahName: target.surahName,
      );
      if (state.isActive) {
        state = state.copyWith(isLoading: false, isPlaying: true);
      }
    } catch (error) {
      AppLog.w('verse playback failed: ${error.runtimeType}', name: _log);
      if (state.isActive) {
        state = state.copyWith(isLoading: false, isPlaying: false);
      }
    } finally {
      _busy = false;
    }
  }

  /// Next verse, else the first verse of the next surah.
  Future<void> _advance() async {
    final order = state.verseOrder;
    final index = order.indexOf(state.currentVerseKey ?? '');
    if (index >= 0 && index < order.length - 1) {
      await _playVerse(_at(order[index + 1]));
      return;
    }
    final surahId =
        state.chapterId ?? surahIdOfVerseKey(state.currentVerseKey ?? '');
    if (surahId >= lastSurahId) {
      await stop();
      return;
    }
    _busy = true;
    state = state.copyWith(isLoading: true, isPlaying: false);
    try {
      final next = surahId + 1;
      final urls = await ref
          .read(quranAudioCatalogRepositoryProvider)
          .verseAudioUrls(state.reciterId, next);
      final nextOrder = orderedVerseKeys(urls.keys);
      if (nextOrder.isEmpty) throw StateError('no verse audio');
      final surah = await ref.read(surahProvider(next).future);
      if (!state.isActive) return;
      await _playVerse(
        VerseAudioState(
          currentVerseKey: nextOrder.first,
          chapterId: next,
          reciterId: state.reciterId,
          surahName: surah?.nameSimple ?? '',
          urls: urls,
          verseOrder: nextOrder,
        ),
      );
    } catch (error) {
      AppLog.w('next surah audio failed: ${error.runtimeType}', name: _log);
      if (state.isActive) {
        state = state.copyWith(isLoading: false, isPlaying: false);
      }
    } finally {
      _busy = false;
    }
  }

  void _onStatus(PlayerStatus status) {
    if (!_owns || !state.isActive) return;
    // Advance on natural completion only, never while loading a source.
    if (status.phase == PlayerPhase.completed) {
      if (!_busy) unawaited(_advance());
      return;
    }
    state = state.copyWith(
      isPlaying: status.playing,
      isLoading: status.isLoading,
    );
  }

  /// AUDIO_PLAYBACK_FAILED: stop cleanly, no automatic skip.
  void _onError() {
    if (!_owns || !state.isActive) return;
    _busy = false;
    state = state.copyWith(isLoading: false, isPlaying: false);
  }

  void _clear() {
    state = const VerseAudioState();
    _player.releaseControls(_owner);
  }
}

final verseAudioProvider =
    NotifierProvider<VerseAudioNotifier, VerseAudioState>(
      VerseAudioNotifier.new,
    );
