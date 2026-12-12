/// CDN of quran.com verse recitations.
const String quranVerseAudioCdn = 'https://verses.quran.com/';

/// Playable URL of a verse recitation as quran.com returns it: absolute
/// (`https://…`), protocol-relative (`//mirrors…`) or relative to the CDN
/// (`Alafasy/mp3/001001.mp3`). `null` when empty.
String? verseAudioUrl(Object? raw) {
  if (raw is! String) return null;
  final url = raw.trim();
  if (url.isEmpty) return null;
  final lower = url.toLowerCase();
  if (lower.startsWith('https://') || lower.startsWith('http://')) return url;
  if (url.startsWith('//')) return 'https:$url';
  return '$quranVerseAudioCdn${url.replaceFirst(RegExp('^/+'), '')}';
}
