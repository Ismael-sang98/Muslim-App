import 'media_controls.dart';

/// Coarse state of the shared player.
enum PlayerPhase { idle, loading, ready, completed }

/// Snapshot of the shared player: whether it plays and its phase.
class PlayerStatus {
  const PlayerStatus({required this.playing, required this.phase});

  final bool playing;
  final PlayerPhase phase;

  bool get isLoading => phase == PlayerPhase.loading;
}

/// The single Quran player shared by the verse and full-surah modes,
/// exposed to Android as a media session (PRD M10.4). Implemented by
/// `QuranAudioHandler`; tests use a fake.
abstract interface class QuranAudioPlayer {
  Stream<PlayerStatus> get statusStream;

  /// Playback errors (`AUDIO_PLAYBACK_FAILED`).
  Stream<Object> get errorStream;

  Stream<Duration> get positionStream;

  Stream<Duration?> get durationStream;

  Duration get position;

  Duration? get duration;

  /// Mode currently driving the notification controls, if any.
  AudioPlaybackOwner? get controlsOwner;

  /// Gives the notification controls to [owner] (TX-10).
  void claimControls(AudioPlaybackOwner owner, MediaControlCallbacks callbacks);

  /// No effect unless [owner] holds the controls (DEF-04).
  void releaseControls(AudioPlaybackOwner owner);

  Future<void> playVerse({
    required String url,
    required String verseKey,
    required int chapterId,
    required String surahName,
  });

  Future<void> playSurah({
    required String url,
    required int chapterId,
    required String surahName,
    required String reciterName,
    Duration initialPosition = Duration.zero,
  });

  Future<void> play();

  Future<void> pause();

  Future<void> seek(Duration position);

  /// Stops playback, then calls the owner's `onStop`.
  Future<void> stop();
}
