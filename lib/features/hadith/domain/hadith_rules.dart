import '../../../core/config/hadith_editions.dart';
import '../../../core/utils/turkish_text.dart';
import 'hadith.dart';

/// Collection shown when none is chosen, and the one of the daily hadith.
const String defaultHadithCollection = 'bukhari';

/// Edition of [collection] in [lang] (PRD M12.1); when the language has none,
/// the English edition with `usedFallback` (shown with a badge). `null` for
/// an unknown collection.
({String id, bool usedFallback})? resolveEdition(
  String lang,
  String collection,
) {
  final own = editionFor(lang, collection);
  if (own != null) return (id: own, usedFallback: false);
  final english = editionFor('en', collection);
  if (english == null) return null;
  return (id: english, usedFallback: true);
}

/// Hadiths worth showing: those with a non-empty text.
List<Hadith> readableHadiths(List<Hadith> hadiths) => [
  for (final hadith in hadiths)
    if (hadith.text.isNotEmpty) hadith,
];

/// Hadith of the day (PRD §5.9): `items[dayOfYear mod |items|]`, where
/// `dayOfYear` counts from 1 January (base 0). `null` without items.
Hadith? dailyHadith(List<Hadith> hadiths, DateTime date) {
  final items = readableHadiths(hadiths);
  if (items.isEmpty) return null;
  final day = DateTime.utc(date.year, date.month, date.day);
  final dayOfYear = day.difference(DateTime.utc(date.year)).inDays;
  return items[dayOfYear % items.length];
}

/// Folded, lower-case form used by the search (Turkish letters folded, so
/// `"sabir"` finds `"Sabır"`).
String foldForSearch(String input) => foldTurkish(input).toLowerCase();

/// Search over one edition, built once per edition so typing only scans
/// pre-folded texts. A query matches a hadith whose text contains it, or
/// whose number it is exactly.
class HadithSearchIndex {
  HadithSearchIndex(List<Hadith> hadiths)
    : hadiths = readableHadiths(hadiths),
      _folded = [
        for (final hadith in readableHadiths(hadiths))
          foldForSearch(hadith.text),
      ];

  /// The readable hadiths, in edition order.
  final List<Hadith> hadiths;
  final List<String> _folded;

  /// Every readable hadith when [query] is blank.
  List<Hadith> search(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return hadiths;
    final needle = foldForSearch(trimmed);
    final number = int.tryParse(trimmed);
    return [
      for (var i = 0; i < hadiths.length; i++)
        if (hadiths[i].number == number || _folded[i].contains(needle))
          hadiths[i],
    ];
  }
}

/// A row of the hadith list: a chapter header or a hadith.
sealed class HadithRow {
  const HadithRow();
}

class HadithSectionRow extends HadithRow {
  const HadithSectionRow(this.section);

  final HadithSection section;
}

class HadithItemRow extends HadithRow {
  const HadithItemRow(this.hadith, this.index);

  final Hadith hadith;

  /// Position in all the readable hadiths, i.e. the reader page to open.
  final int index;
}

/// Rows of [visible] (a subset of [all], in order); while browsing, each
/// chapter opens with its header before its first visible hadith.
List<HadithRow> buildHadithRows(
  List<Hadith> all,
  List<Hadith> visible,
  List<HadithSection> sections, {
  required bool browsing,
}) {
  final positions = <int, int>{};
  for (var i = 0; i < all.length; i++) {
    positions.putIfAbsent(all[i].number, () => i);
  }
  final rows = <HadithRow>[];
  HadithSection? current;
  for (final hadith in visible) {
    if (browsing) {
      final section = _sectionOf(sections, hadith.number);
      if (section != null && section != current) {
        rows.add(HadithSectionRow(section));
        current = section;
      }
    }
    rows.add(HadithItemRow(hadith, positions[hadith.number] ?? 0));
  }
  return rows;
}

HadithSection? _sectionOf(List<HadithSection> sections, int number) {
  for (final section in sections) {
    if (section.contains(number)) return section;
  }
  return null;
}

/// Index in [hadiths] of the hadith numbered [number], or `null`.
int? indexOfNumber(List<Hadith> hadiths, int? number) {
  if (number == null) return null;
  for (var i = 0; i < hadiths.length; i++) {
    if (hadiths[i].number == number) return i;
  }
  return null;
}

/// Index of the first hadith of [section] in [hadiths], or `null`.
int? indexOfSection(List<Hadith> hadiths, HadithSection section) {
  for (var i = 0; i < hadiths.length; i++) {
    if (hadiths[i].number >= section.first) return i;
  }
  return null;
}

/// Text size of the hadith texts (in-session preference).
abstract final class HadithFontSize {
  static const double min = 12;
  static const double max = 22;
  static const double initial = 14;
  static const double step = 1;

  static double clamp(double size) => size.clamp(min, max).toDouble();
}

/// Text copied or shared: `"{collection} #{n} ({grade})\n\n{text}"`.
String hadithShareText(String collectionName, Hadith hadith) {
  final grade = hadith.grade.isEmpty ? '' : ' (${hadith.grade})';
  return '$collectionName #${hadith.number}$grade\n\n${hadith.text}';
}

/// Share of an edition download received (ADR 0008): `null` while the total
/// is unknown, else within [0, 1] and floored to the whole percent, so the
/// shown progress changes at most once per percent.
double? downloadFraction(int received, int total) {
  if (total <= 0) return null;
  final percent = (received * 100 ~/ total).clamp(0, 100);
  return percent / 100;
}
