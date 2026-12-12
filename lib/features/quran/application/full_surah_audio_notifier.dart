import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/media_controls.dart';
import '../../../core/audio/quran_audio_handler.dart';
import '../../../core/audio/quran_audio_player.dart';
import '../../../core/log/app_log.dart';
import '../data/local_surah_audio.dart';
import '../domain/audio_catalog.dart';
import '../domain/audio_rules.dart';
import 'quran_audio_providers.dart';
import 'verse_audio_notifier.dart';

/// State of the full-surah mode (GLOSSARY `FullSurahAudioMode`).
class FullSurahAudioState {
  const FullSurahAudioState({
    this.chapterId,
    this.surahName = '',
    this.reciterId,
    this.reciterName = '',
    this.isPlaying = false,
    this.isLoading = false,
    this.tracks = const [],
  });

  final int? chapterId;
  final String surahName;
  final int? reciterId;
  final String reciterName;
  final bool isPlaying;
  final bool isLoading;
  final List<FullSurahTrack> tracks;

  bool get isActive => chapterId != null;

  /// Arabic name of the surah being played, empty when unknown.
  String get arabicName {
    for (final track in tracks) {
      if (track.chapterId == chapterId) return track.arabicName;
    }
    return '';
  }

  FullSurahAudioState copyWith({bool? isPlaying, bool? isLoading}) =>
      FullSurahAudioState(
        chapterId: chapterId,
        surahName: surahName,
        reciterId: reciterId,
        reciterName: reciterName,
        isPlaying: isPlaying ?? this.isPlaying,
        isLoading: isLoading ?? this.isLoading,
        tracks: tracks,
      );
}

/// Full-surah mode (PRD M10.2): the local file when downloaded, otherwise
/// streaming; moves on by itself, skipping unavailable tracks; bookmark
/// every 3 s and on pause / seek / stop. Claims the media controls only
/// when it starts playing (DEF-04).
class FullSurahAudioNotifier extends Notifier<FullSurahAudioState> {
  static const AudioPlaybackOwner _owner = AudioPlaybackOwner.fullSurah;
  static const String _log = 'FullSurahAudio';

  late QuranAudioPlayer _player;
  Timer? _bookmarkTimer;
  bool _busy = false;

  @override
  FullSurahAudioState build() {
    _player = ref.watch(quranAudioPlayerProvider);
    final status = _player.statusStream.listen(_onStatus);
    final errors = _player.errorStream.listen((_) => _onError());
    ref.onDispose(() {
      _bookmarkTimer?.cancel();
      unawaited(status.cancel());
      unawaited(errors.cancel());
      _player.releaseControls(_owner);
    });
    return const FullSurahAudioState();
  }

  bool get _owns => _player.controlsOwner == _owner;

  FullSurahBookmarkNotifier get _bookmark =>
      ref.read(fullSurahBookmarkProvider.notifier);

  /// Plays [track] from [initialPosition]; stops the verse mode first
  /// (M10.3). A track with neither file nor URL is ignored.
  Future<void> playTrack({
    required FullSurahTrack track,
    required List<FullSurahTrack> tracks,
    required int reciterId,
    required String reciterName,
    Duration initialPosition = Duration.zero,
  }) async {
    if (_busy) return;
    _busy = true;
    try {
      final source = await _source(reciterId, track);
      if (source == null) return;
      await ref.read(verseAudioProvider.notifier).stop();
      _player.claimControls(
        _owner,
        MediaControlCallbacks(
          onNext: playNext,
          onPrevious: playPrevious,
          onStop: _clear,
        ),
      );
      state = FullSurahAudioState(
        chapterId: track.chapterId,
        surahName: track.name,
        reciterId: reciterId,
        reciterName: reciterName,
        tracks: tracks,
        isLoading: true,
      );
      await _player.playSurah(
        url: source,
        chapterId: track.chapterId,
        surahName: track.name,
        reciterName: reciterName,
        initialPosition: initialPosition,
      );
      await _bookmark.saveTrack(
        reciterId: reciterId,
        track: track,
        reciterName: reciterName,
        position: _player.position,
        duration: _player.duration,
      );
      if (state.isActive) {
        state = state.copyWith(isLoading: false, isPlaying: true);
      }
      _startBookmarkTimer();
    } catch (error) {
      AppLog.w('surah playback failed: ${error.runtimeType}', name: _log);
      if (state.isActive) await _player.stop().catchError((Object _) {});
      _clear();
    } finally {
      _busy = false;
    }
  }

  Future<void> togglePause() async {
    if (!state.isActive) return;
    await (state.isPlaying ? _player.pause() : _player.play());
    await _saveBookmark();
  }

  Future<void> seek(Duration position) async {
    await _player.seek(position);
    await _saveBookmark();
  }

  Future<void> playNext() => _moveBy(1);

  Future<void> playPrevious() => _moveBy(-1);

  Future<void> stop() async {
    if (!state.isActive) return;
    await _saveBookmark();
    _busy = false;
    await _player.stop();
    _clear();
  }

  /// Next playable track in [direction]; past the last one, stop.
  Future<void> _moveBy(int direction) async {
    final reciterId = state.reciterId;
    if (_busy || reciterId == null) return;
    final tracks = state.tracks;
    final from = tracks.indexWhere((t) => t.chapterId == state.chapterId);
    final downloaded = await _downloaded(reciterId);
    final next = nextPlayableTrackIndex(
      tracks,
      from,
      direction,
      (track) => track.isAvailable || downloaded.contains(track.chapterId),
    );
    if (next == null) {
      if (direction > 0) await stop();
      return;
    }
    await playTrack(
      track: tracks[next],
      tracks: tracks,
      reciterId: reciterId,
      reciterName: state.reciterName,
    );
  }

  /// The downloaded file first (offline), then the stream URL.
  Future<String?> _source(int reciterId, FullSurahTrack track) async {
    try {
      final path = await ref
          .read(localSurahAudioProvider)
          .pathOf(reciterId, track.chapterId);
      if (path != null) return Uri.file(path).toString();
    } catch (error) {
      AppLog.w('local audio lookup failed: ${error.runtimeType}', name: _log);
    }
    return track.isAvailable ? track.url : null;
  }

  Future<Set<int>> _downloaded(int reciterId) async {
    try {
      return await ref
          .read(localSurahAudioProvider)
          .downloadedChapters(reciterId);
    } catch (_) {
      return const {};
    }
  }

  Future<void> _saveBookmark() async {
    final reciterId = state.reciterId;
    final chapterId = state.chapterId;
    if (_busy || reciterId == null || chapterId == null) return;
    await _bookmark.savePosition(
      reciterId: reciterId,
      chapterId: chapterId,
      position: _player.position,
      duration: _player.duration,
    );
  }

  void _startBookmarkTimer() {
    _bookmarkTimer?.cancel();
    _bookmarkTimer = Timer.periodic(bookmarkSaveInterval, (_) {
      if (state.isPlaying) unawaited(_saveBookmark());
    });
  }

  void _onStatus(PlayerStatus status) {
    if (!_owns || !state.isActive) return;
    if (status.phase == PlayerPhase.completed) {
      if (!_busy) unawaited(playNext());
      return;
    }
    state = state.copyWith(
      isPlaying: status.playing,
      isLoading: status.isLoading,
    );
  }

  void _onError() {
    if (!_owns || !state.isActive) return;
    _busy = false;
    state = state.copyWith(isLoading: false, isPlaying: false);
  }

  void _clear() {
    _bookmarkTimer?.cancel();
    _bookmarkTimer = null;
    state = const FullSurahAudioState();
    _player.releaseControls(_owner);
  }
}

final fullSurahAudioProvider =
    NotifierProvider<FullSurahAudioNotifier, FullSurahAudioState>(
      FullSurahAudioNotifier.new,
    );
