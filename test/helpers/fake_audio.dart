import 'dart:async';

import 'package:namaz_vakti/core/audio/media_controls.dart';
import 'package:namaz_vakti/core/audio/quran_audio_player.dart';
import 'package:namaz_vakti/features/quran/data/local_surah_audio.dart';

/// [QuranAudioPlayer] double: records sources, drives status and errors,
/// keeps the real media-controls ownership rules (TX-10).
class FakeAudioPlayer implements QuranAudioPlayer {
  final StreamController<PlayerStatus> _status = StreamController.broadcast();
  final StreamController<Object> _errors = StreamController.broadcast();
  final MediaControlsOwnership ownership = MediaControlsOwnership();

  /// Every source asked for, in order.
  final List<String> played = [];
  Duration? lastInitialPosition;
  int stopCalls = 0;
  bool playing = false;
  Object? failNextPlay;

  @override
  Duration position = Duration.zero;

  @override
  Duration? duration;

  /// The current track ends by itself.
  void complete() => _status.add(
    const PlayerStatus(playing: false, phase: PlayerPhase.completed),
  );

  void emit(PlayerStatus status) => _status.add(status);

  void fail(Object error) => _errors.add(error);

  @override
  Stream<PlayerStatus> get statusStream => _status.stream;

  @override
  Stream<Object> get errorStream => _errors.stream;

  @override
  Stream<Duration> get positionStream => const Stream.empty();

  @override
  Stream<Duration?> get durationStream => const Stream.empty();

  @override
  AudioPlaybackOwner? get controlsOwner => ownership.owner;

  @override
  void claimControls(AudioPlaybackOwner owner, MediaControlCallbacks c) =>
      ownership.claim(owner, c);

  @override
  void releaseControls(AudioPlaybackOwner owner) => ownership.release(owner);

  Future<void> _start(String url) async {
    final failure = failNextPlay;
    failNextPlay = null;
    if (failure != null) throw failure;
    played.add(url);
    playing = true;
  }

  @override
  Future<void> playVerse({
    required String url,
    required String verseKey,
    required int chapterId,
    required String surahName,
  }) => _start(url);

  @override
  Future<void> playSurah({
    required String url,
    required int chapterId,
    required String surahName,
    required String reciterName,
    Duration initialPosition = Duration.zero,
  }) {
    lastInitialPosition = initialPosition;
    return _start(url);
  }

  @override
  Future<void> play() async => playing = true;

  @override
  Future<void> pause() async => playing = false;

  @override
  Future<void> seek(Duration position) async => this.position = position;

  @override
  Future<void> stop() async {
    stopCalls++;
    playing = false;
    ownership.callbacks?.onStop();
  }
}

/// Downloaded surahs held in memory: `{reciterId: {chapterId}}`.
class FakeLocalSurahAudio implements LocalSurahAudio {
  final Map<int, Set<int>> files = {};

  @override
  Future<String?> pathOf(int reciterId, int chapterId) async =>
      (files[reciterId]?.contains(chapterId) ?? false)
      ? '/data/quran_audio/$reciterId/$chapterId.mp3'
      : null;

  @override
  Future<Set<int>> downloadedChapters(int reciterId) async =>
      files[reciterId] ?? const {};
}
