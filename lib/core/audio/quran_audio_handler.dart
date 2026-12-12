import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../log/app_log.dart';
import 'media_controls.dart';
import 'quran_audio_player.dart';

late final QuranAudioHandler quranAudioHandler;

/// The shared Quran player; overridden with a fake in tests.
final quranAudioPlayerProvider = Provider<QuranAudioPlayer>(
  (_) => quranAudioHandler,
);

/// Starts the Android media service shared by both Quran playback modes.
Future<void> initializeQuranAudioService() async {
  try {
    quranAudioHandler = await AudioService.init(
      builder: QuranAudioHandler.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'com.ismaeldev.muslim.quran_audio',
        androidNotificationChannelName: 'Quran audio',
        androidNotificationChannelDescription:
            'Background playback and lock-screen controls for Quran recitation',
        androidStopForegroundOnPause: false,
      ),
    );
  } catch (error) {
    // Keep in-app playback when the platform media service cannot start.
    AppLog.w('audio service unavailable', name: _log, error: error);
    quranAudioHandler = QuranAudioHandler();
  }
}

const String _log = 'QuranAudioHandler';

/// Owns the shared [AudioPlayer] and exposes it to Android as a media
/// session. The notification controls belong to one mode at a time
/// (TX-10): [claimControls] / [releaseControls].
class QuranAudioHandler extends BaseAudioHandler
    with SeekHandler
    implements QuranAudioPlayer {
  QuranAudioHandler() {
    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object error, StackTrace _) {
        // Only the type: a local file source would expose an absolute path.
        AppLog.w('playback failed: ${error.runtimeType}', name: _log);
        _errors.add(error);
        playbackState.add(
          playbackState.value.copyWith(
            playing: false,
            processingState: AudioProcessingState.idle,
          ),
        );
      },
    );
  }

  // Spoken word needs far less than Android's default ~50 s buffer
  // (docs/02 §6: min 10 s / max 30 s).
  final AudioPlayer _player = AudioPlayer(
    audioLoadConfiguration: const AudioLoadConfiguration(
      androidLoadControl: AndroidLoadControl(
        minBufferDuration: Duration(seconds: 10),
        maxBufferDuration: Duration(seconds: 30),
        bufferForPlaybackDuration: Duration(seconds: 1),
        bufferForPlaybackAfterRebufferDuration: Duration(seconds: 3),
        targetBufferBytes: 4 * 1024 * 1024,
        prioritizeTimeOverSizeThresholds: true,
        backBufferDuration: Duration.zero,
      ),
    ),
  );
  final StreamController<Object> _errors = StreamController.broadcast();
  final MediaControlsOwnership _controls = MediaControlsOwnership();

  @override
  Stream<PlayerStatus> get statusStream => _player.playerStateStream
      .map(
        (state) => PlayerStatus(
          playing: state.playing,
          phase: switch (state.processingState) {
            ProcessingState.idle => PlayerPhase.idle,
            ProcessingState.loading ||
            ProcessingState.buffering => PlayerPhase.loading,
            ProcessingState.ready => PlayerPhase.ready,
            ProcessingState.completed => PlayerPhase.completed,
          },
        ),
      )
      // Errors are reported once, on [errorStream].
      .handleError((Object _) {});

  @override
  Stream<Object> get errorStream => _errors.stream;

  @override
  Stream<Duration> get positionStream => _player.positionStream;

  @override
  Stream<Duration?> get durationStream => _player.durationStream;

  @override
  Duration get position => _player.position;

  @override
  Duration? get duration => _player.duration;

  @override
  AudioPlaybackOwner? get controlsOwner => _controls.owner;

  @override
  void claimControls(
    AudioPlaybackOwner owner,
    MediaControlCallbacks callbacks,
  ) => _controls.claim(owner, callbacks);

  @override
  void releaseControls(AudioPlaybackOwner owner) => _controls.release(owner);

  @override
  Future<void> playVerse({
    required String url,
    required String verseKey,
    required int chapterId,
    required String surahName,
  }) async {
    mediaItem.add(
      MediaItem(
        id: url,
        album: 'Quran',
        title: surahName.isEmpty ? 'Quran $chapterId' : surahName,
        artist: 'Quran · $verseKey',
        extras: <String, dynamic>{'chapterId': chapterId, 'verseKey': verseKey},
      ),
    );
    await _player.setAudioSource(AudioSource.uri(Uri.parse(url)));
    unawaited(_player.play());
  }

  @override
  Future<void> playSurah({
    required String url,
    required int chapterId,
    required String surahName,
    required String reciterName,
    Duration initialPosition = Duration.zero,
  }) async {
    mediaItem.add(
      MediaItem(
        id: url,
        album: 'Quran',
        title: surahName.isEmpty ? 'Quran $chapterId' : surahName,
        artist: reciterName,
        extras: <String, dynamic>{'mode': 'full_surah', 'chapterId': chapterId},
      ),
    );
    await _player.setAudioSource(
      AudioSource.uri(Uri.parse(url)),
      initialPosition: initialPosition,
    );
    unawaited(_player.play());
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async => _controls.callbacks?.onNext();

  @override
  Future<void> skipToPrevious() async => _controls.callbacks?.onPrevious();

  @override
  Future<void> stop() async {
    await _player.stop();
    mediaItem.add(null);
    _controls.callbacks?.onStop();
  }

  void _broadcastState(PlaybackEvent event) {
    final isPlaying = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: <MediaControl>[
          MediaControl.skipToPrevious,
          if (isPlaying) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
          MediaControl.skipToNext,
        ],
        systemActions: const <MediaAction>{MediaAction.seek},
        androidCompactActionIndices: const <int>[0, 1, 3],
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: isPlaying,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ),
    );
  }
}
