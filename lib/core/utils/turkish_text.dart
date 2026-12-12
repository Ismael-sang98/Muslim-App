/// Turkish letters and circumflexed vowels folded to their ASCII base.
const Map<String, String> _turkishFolds = {
  'İ': 'I',
  'ı': 'i',
  'Ş': 'S',
  'ş': 's',
  'Ğ': 'G',
  'ğ': 'g',
  'Ç': 'C',
  'ç': 'c',
  'Ö': 'O',
  'ö': 'o',
  'Ü': 'U',
  'ü': 'u',
  'Â': 'A',
  'â': 'a',
  'Î': 'I',
  'î': 'i',
  'Û': 'U',
  'û': 'u',
};

final RegExp _parenthesised = RegExp(r'\(.*?\)');
final RegExp _nonAlphanumeric = RegExp('[^a-z0-9]');

/// Replaces Turkish letters by their ASCII base, keeping the case
/// (`"İstanbul"` → `"Istanbul"`). Folding before `toLowerCase` avoids the
/// dotted `i̇` that `"İ".toLowerCase()` produces.
String foldTurkish(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_turkishFolds[char] ?? char);
  }
  return buffer.toString();
}

/// Case- and diacritic-insensitive search key (`SelectionSheet` filtering).
String searchKey(String input) => foldTurkish(input).toLowerCase();

/// docs/01 §5.8 `normalize`: folded, lower-cased, without `(…)` and without
/// anything outside `[a-z0-9]` (`"MUŞ (Merkez)"` → `"mus"`).
String normalizePlaceName(String input) => searchKey(
  input,
).replaceAll(_parenthesised, '').replaceAll(_nonAlphanumeric, '');
