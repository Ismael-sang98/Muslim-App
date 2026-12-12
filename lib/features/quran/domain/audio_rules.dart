import '../../../core/utils/turkish_text.dart';
import 'audio_catalog.dart';

/// Interval of the full-surah bookmark save while playing (PRD M10.2).
const Duration bookmarkSaveInterval = Duration(seconds: 3);

/// Default verse reciter (Mishari Rashid al-`Afasy, PRD M10.1).
const int defaultVerseReciterId = 7;

/// Last surah: the verse mode stops after it (PRD M10.1).
const int lastSurahId = 114;

/// Surah of a `"S:V"` verse key; [fallback] when unreadable.
int surahIdOfVerseKey(String verseKey, {int fallback = 1}) =>
    int.tryParse(verseKey.split(':').first) ?? fallback;

/// Verse number of a `"S:V"` verse key, `null` when unreadable.
int? verseNumberOfVerseKey(String verseKey) {
  final parts = verseKey.split(':');
  return parts.length == 2 ? int.tryParse(parts.last) : null;
}

/// The keys of a surah's verse URLs in reading order (surah, then verse).
List<String> orderedVerseKeys(Iterable<String> keys) {
  int part(String key, int index) {
    final parts = key.split(':');
    return parts.length > index ? int.tryParse(parts[index]) ?? 0 : 0;
  }

  return keys.toList()..sort((a, b) {
    final bySurah = part(a, 0).compareTo(part(b, 0));
    return bySurah != 0 ? bySurah : part(a, 1).compareTo(part(b, 1));
  });
}

/// Index of the first playable track after [from] in [direction] (+1 or
/// −1), skipping the unplayable ones (PRD M10.2); `null` past either end.
int? nextPlayableTrackIndex(
  List<FullSurahTrack> tracks,
  int from,
  int direction,
  bool Function(FullSurahTrack track) isPlayable,
) {
  for (var i = from + direction; i >= 0 && i < tracks.length; i += direction) {
    if (isPlayable(tracks[i])) return i;
  }
  return null;
}

/// Tracks whose name (accent- and case-insensitive), Arabic name or
/// number matches [query]; every track for an empty query.
List<FullSurahTrack> filterTracks(List<FullSurahTrack> tracks, String query) {
  final trimmed = query.trim();
  if (trimmed.isEmpty) return tracks;
  final key = searchKey(trimmed);
  final number = int.tryParse(trimmed);
  return [
    for (final track in tracks)
      if (track.chapterId == number ||
          searchKey(track.name).contains(key) ||
          track.arabicName.contains(trimmed))
        track,
  ];
}

/// Size of a recording for display: `"8.4 MB"`, `"37 MB"`; `null` unknown.
String? formatAudioSize(int bytes) {
  if (bytes <= 0) return null;
  final megabytes = bytes / (1024 * 1024);
  return '${megabytes.toStringAsFixed(megabytes >= 10 ? 0 : 1)} MB';
}
