/// Arabic text size of the reader (PRD M9.4): 16–40, step 2, default 24.
abstract final class ArabicFontSize {
  static const double min = 16;
  static const double max = 40;
  static const double step = 2;
  static const double defaultSize = 24;

  static double clamp(double size) => size.clamp(min, max).toDouble();

  static double increase(double size) => clamp(size + step);

  static double decrease(double size) => clamp(size - step);

  /// Stored value (`"24.0"`), default when absent or unreadable.
  static double parse(String? raw) {
    final value = double.tryParse(raw ?? '');
    return value == null ? defaultSize : clamp(value);
  }
}

/// Translation size derived from the Arabic size (PRD §5.14):
/// `clamp(round(arabic × 15 / 24), 10, 22)` — 24 ⇒ 15, 16 ⇒ 10, 40 ⇒ 22.
double translationFontSize(double arabicFontSize) =>
    (arabicFontSize * 15 / 24).roundToDouble().clamp(10, 22).toDouble();

/// `"S:V"` typed in the search field (PRD M9.3).
class VerseReference {
  const VerseReference(this.surahId, this.verseNumber);

  final int surahId;
  final int verseNumber;

  @override
  bool operator ==(Object other) =>
      other is VerseReference &&
      other.surahId == surahId &&
      other.verseNumber == verseNumber;

  @override
  int get hashCode => Object.hash(surahId, verseNumber);
}

final RegExp _reference = RegExp(r'^(\d{1,3})\s*:\s*(\d{1,3})$');

/// The reference in [query], or `null` when it is not `S:V` with a surah in
/// [1, 114] and a verse ≥ 1 (the verse is clamped once the surah is known).
VerseReference? parseVerseReference(String query) {
  final match = _reference.firstMatch(query.trim());
  if (match == null) return null;
  final surahId = int.parse(match.group(1)!);
  final verseNumber = int.parse(match.group(2)!);
  if (surahId < 1 || surahId > 114 || verseNumber < 1) return null;
  return VerseReference(surahId, verseNumber);
}

/// Minimum query length that turns the Quran screen into search mode.
const int quranSearchMinLength = 2;

/// Whether [query] switches the Quran screen to search mode.
bool isQuranSearchActive(String query) =>
    query.trim().length >= quranSearchMinLength;

/// `m:ss` of a recitation position (`h:mm:ss` from one hour, as a long
/// surah lasts); a negative duration reads `0:00`.
String formatPlaybackTime(Duration duration) {
  final seconds = duration.isNegative ? 0 : duration.inSeconds;
  String two(int value) => value.toString().padLeft(2, '0');
  final rest = two(seconds % 60);
  if (seconds < 3600) return '${seconds ~/ 60}:$rest';
  return '${seconds ~/ 3600}:${two(seconds % 3600 ~/ 60)}:$rest';
}
