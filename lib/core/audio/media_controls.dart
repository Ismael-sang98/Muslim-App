/// Playback mode that may own the media notification and lock-screen
/// controls (docs/03 §2.5 `AudioPlaybackOwner`).
enum AudioPlaybackOwner { verse, fullSurah }

/// What the notification buttons do for the mode that owns them.
class MediaControlCallbacks {
  const MediaControlCallbacks({
    required this.onNext,
    required this.onPrevious,
    required this.onStop,
  });

  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;

  /// Called once the player has stopped (notification « stop » included).
  final void Function() onStop;
}

/// Single owner of the media controls (TX-10, DEF-04): only the mode that
/// starts playing claims them, and only the owner can release them.
class MediaControlsOwnership {
  AudioPlaybackOwner? _owner;
  MediaControlCallbacks? _callbacks;

  AudioPlaybackOwner? get owner => _owner;

  MediaControlCallbacks? get callbacks => _callbacks;

  void claim(AudioPlaybackOwner owner, MediaControlCallbacks callbacks) {
    _owner = owner;
    _callbacks = callbacks;
  }

  /// `false` (and nothing changes) when [owner] is not the current owner.
  bool release(AudioPlaybackOwner owner) {
    if (_owner != owner) return false;
    _owner = null;
    _callbacks = null;
    return true;
  }
}
