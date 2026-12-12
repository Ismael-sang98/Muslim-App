/// CDN of quran.com verse recitations.
const String quranVerseAudioCdn = 'https://verses.quran.com/';

/// Playable URL of a verse recitation as quran.com returns it: absolute
/// (`https://…`), protocol-relative (`//mirrors…`) or relative to the CDN
/// (`Alafasy/mp3/001001.mp3`). Cleartext `http://` is upgraded to
/// `https://` (SEC-11: Android blocks cleartext playback). `null` when empty.
String? verseAudioUrl(Object? raw) {
  if (raw is! String) return null;
  final url = raw.trim();
  if (url.isEmpty) return null;
  final lower = url.toLowerCase();
  if (lower.startsWith('https://')) return url;
  if (lower.startsWith('http://')) return 'https://${url.substring(7)}';
  if (url.startsWith('//')) return 'https:$url';
  return '$quranVerseAudioCdn${url.replaceFirst(RegExp('^/+'), '')}';
}
