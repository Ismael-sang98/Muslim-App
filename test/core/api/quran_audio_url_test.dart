import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/quran_audio_url.dart';

void main() {
  test('absolute URLs are kept', () {
    expect(
      verseAudioUrl('https://mirrors.quranicaudio.com/a.mp3'),
      'https://mirrors.quranicaudio.com/a.mp3',
    );
  });

  test('SEC-11: cleartext URLs are upgraded to https', () {
    expect(
      verseAudioUrl('http://mirrors.quranicaudio.com/a.mp3'),
      'https://mirrors.quranicaudio.com/a.mp3',
    );
    expect(
      verseAudioUrl('HTTP://mirrors.quranicaudio.com/a.mp3'),
      'https://mirrors.quranicaudio.com/a.mp3',
    );
  });

  test('protocol-relative URLs get https', () {
    expect(
      verseAudioUrl('//mirrors.quranicaudio.com/everyayah/a.mp3'),
      'https://mirrors.quranicaudio.com/everyayah/a.mp3',
    );
  });

  test('relative paths are resolved on the verse CDN', () {
    expect(
      verseAudioUrl('Alafasy/mp3/001001.mp3'),
      'https://verses.quran.com/Alafasy/mp3/001001.mp3',
    );
    expect(
      verseAudioUrl('/Alafasy/mp3/001001.mp3'),
      'https://verses.quran.com/Alafasy/mp3/001001.mp3',
    );
  });

  test('empty or missing URLs are skipped', () {
    expect(verseAudioUrl(''), isNull);
    expect(verseAudioUrl(null), isNull);
  });
}
