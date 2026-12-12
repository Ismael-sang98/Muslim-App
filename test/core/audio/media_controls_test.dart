import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/audio/media_controls.dart';

void main() {
  MediaControlCallbacks callbacks() => MediaControlCallbacks(
    onNext: () async {},
    onPrevious: () async {},
    onStop: () {},
  );

  group('MediaControlsOwnership (TX-10)', () {
    test('the last mode to claim owns the controls', () {
      final ownership = MediaControlsOwnership();
      final verse = callbacks();
      final surah = callbacks();
      ownership.claim(AudioPlaybackOwner.verse, verse);
      ownership.claim(AudioPlaybackOwner.fullSurah, surah);
      expect(ownership.owner, AudioPlaybackOwner.fullSurah);
      expect(ownership.callbacks, same(surah));
    });

    test('DEF-04: a non-owner release changes nothing', () {
      final ownership = MediaControlsOwnership();
      final surah = callbacks();
      ownership.claim(AudioPlaybackOwner.fullSurah, surah);
      expect(ownership.release(AudioPlaybackOwner.verse), isFalse);
      expect(ownership.owner, AudioPlaybackOwner.fullSurah);
      expect(ownership.callbacks, same(surah));
    });

    test('the owner release frees the controls', () {
      final ownership = MediaControlsOwnership()
        ..claim(AudioPlaybackOwner.verse, callbacks());
      expect(ownership.release(AudioPlaybackOwner.verse), isTrue);
      expect(ownership.owner, isNull);
      expect(ownership.callbacks, isNull);
    });
  });
}
