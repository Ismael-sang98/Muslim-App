import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

late final QuranAudioHandler quranAudioHandler;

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
  } catch (_) {
    // Preserve the former in-app playback if the platform media service cannot
    // initialise on an unsupported device.
    quranAudioHandler = QuranAudioHandler();
  }
}

/// Owns the shared [AudioPlayer] while exposing it to Android as a media
/// session. Each Quran playback mode keeps control of its own queue.
class QuranAudioHandler extends BaseAudioHandler with SeekHandler {
  // One shared player is used for both playback modes. Android's default
  // buffer can retain roughly 50 seconds (and a comparatively large target
  // byte buffer), which is unnecessary for spoken-word Quran recitation.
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

  Future<void> Function()? onSkipToNextRequested;
  Future<void> Function()? onSkipToPreviousRequested;
  void Function()? onStopRequested;

  QuranAudioHandler() {
    _player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object _, StackTrace _) {
        playbackState.add(
          playbackState.value.copyWith(
            playing: false,
            processingState: AudioProcessingState.idle,
          ),
        );
      },
    );
  }

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<PlaybackEvent> get playbackEventStream => _player.playbackEventStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Duration get currentPosition => _player.position;
  Duration? get currentDuration => _player.duration;

  void setControlCallbacks({
    required Future<void> Function() onNext,
    required Future<void> Function() onPrevious,
    required void Function() onStop,
  }) {
    onSkipToNextRequested = onNext;
    onSkipToPreviousRequested = onPrevious;
    onStopRequested = onStop;
  }

  Future<void> loadAndPlayVerse({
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

  Future<void> loadAndPlaySurah({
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
  Future<void> skipToNext() async {
    await onSkipToNextRequested?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    await onSkipToPreviousRequested?.call();
  }

  @override
  Future<void> stop() async {
    await _player.stop();
    mediaItem.add(null);
    onStopRequested?.call();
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
