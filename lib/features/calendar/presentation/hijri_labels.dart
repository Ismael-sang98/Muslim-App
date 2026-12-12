import '../../../l10n/app_localizations.dart';
import '../domain/hijri_days.dart';

/// "3 Recep 1448" in the app language.
String hijriFull(AppLocalizations l10n, HijriDate date) =>
    '${date.day} ${l10n.hijriMonth('m${date.month}')} ${date.year}';

/// Caption of a calendar cell: the Hijri day, plus the abbreviated month on
/// the first day of a Hijri month (ADR 0006 §3.1).
String hijriCellLabel(AppLocalizations l10n, HijriDate date) => date.day == 1
    ? '1 ${l10n.hijriMonthShort('m${date.month}')}'
    : date.day.toString();

/// Months covered by [first]…[last]: "Cemaziyelahir – Recep 1448", or with
/// both years when they differ.
String hijriSpanLabel(AppLocalizations l10n, HijriDate first, HijriDate last) {
  String month(HijriDate d) => l10n.hijriMonth('m${d.month}');
  if (first.month == last.month && first.year == last.year) {
    return '${month(first)} ${first.year}';
  }
  if (first.year == last.year) {
    return '${month(first)} – ${month(last)} ${last.year}';
  }
  return '${month(first)} ${first.year} – ${month(last)} ${last.year}';
}
