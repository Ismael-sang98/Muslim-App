import '../../../core/api/app_exception.dart';
import '../../../core/log/app_log.dart';
import '../domain/hadith.dart';

/// JSON of an edition, from the CDN or from `hadith_cache` (docs/04 §3.4,
/// TRD normalisation): HTML stripped, spaces collapsed, grade = first
/// non-empty, sections sorted by first hadith. A hadith whose
/// `hadithnumber` is not an integer is skipped and logged
/// (`HADITH_PARSE_ERROR`, partial). A payload that is not an edition throws
/// [FormatException].
abstract final class HadithCodec {
  static const String _logName = 'Hadith';

  static HadithEdition decode(String id, Object? json) {
    if (json is! Map) throw const FormatException('edition is not an object');
    final rawHadiths = json['hadiths'];
    if (rawHadiths is! List) throw const FormatException('no hadiths list');
    final metadata = json['metadata'];
    final meta = metadata is Map ? metadata : const <Object?, Object?>{};
    final name = meta['name'];
    final hadiths = <Hadith>[];
    var skipped = 0;
    for (final raw in rawHadiths) {
      final hadith = raw is Map ? _hadith(raw) : null;
      if (hadith == null) {
        skipped++;
      } else {
        hadiths.add(hadith);
      }
    }
    if (skipped > 0) {
      AppLog.w(
        'Skipped $skipped malformed hadiths in $id',
        name: _logName,
        code: AppErrorCode.hadithParseError,
      );
    }
    return HadithEdition(
      id: id,
      collectionName: name is String ? sanitize(name) : '',
      hadiths: hadiths,
      sections: _sections(json, meta),
    );
  }

  /// Cache form (docs/04 §3.4).
  static Map<String, Object> encode(HadithEdition edition) => {
    'metadata': {'name': edition.collectionName},
    'sections': [
      for (final s in edition.sections)
        {'number': s.number, 'name': s.name, 'first': s.first, 'last': s.last},
    ],
    'hadiths': [
      for (final h in edition.hadiths)
        {
          'hadithnumber': h.number,
          'text': h.text,
          if (h.grade.isNotEmpty) 'grade': h.grade,
        },
    ],
  };

  static Hadith? _hadith(Map<Object?, Object?> json) {
    final number = _integer(json['hadithnumber']);
    if (number == null) return null;
    final text = json['text'];
    return Hadith(
      number: number,
      text: text is String ? sanitize(text) : '',
      // 'grades' = raw API list, 'grade' = flattened cache value.
      grade: _grade(json['grades'] ?? json['grade']),
    );
  }

  /// An integral number (`7` or `7.0`); `7.5`, `"7"` and `null` are rejected.
  static int? _integer(Object? value) {
    if (value is int) return value;
    if (value is double && value.isFinite && value == value.truncate()) {
      return value.toInt();
    }
    return null;
  }

  static String _grade(Object? raw) {
    if (raw is String) return sanitize(raw);
    if (raw is List) {
      for (final entry in raw) {
        final grade = entry is Map ? entry['grade'] : null;
        if (grade is String) {
          final value = sanitize(grade);
          if (value.isNotEmpty) return value;
        }
      }
    }
    return '';
  }

  /// Cache shape (flat `sections`) or API shape (`metadata.sections` names
  /// + `metadata.section_details` ranges).
  static List<HadithSection> _sections(
    Map<Object?, Object?> json,
    Map<Object?, Object?> meta,
  ) {
    final sections = <HadithSection>[];
    final cached = json['sections'];
    if (cached is List) {
      for (final entry in cached.whereType<Map<Object?, Object?>>()) {
        final section = _section(
          entry['number'],
          entry['name'],
          entry['first'],
          entry['last'],
        );
        if (section != null) sections.add(section);
      }
    } else if (meta['sections'] case final Map<Object?, Object?> names) {
      final details = meta['section_details'];
      names.forEach((key, name) {
        final range = details is Map ? details[key] : null;
        if (range is! Map) return;
        final section = _section(
          key,
          name,
          range['hadithnumber_first'],
          range['hadithnumber_last'],
        );
        if (section != null) sections.add(section);
      });
    }
    sections.sort((a, b) => a.first.compareTo(b.first));
    return sections;
  }

  static HadithSection? _section(
    Object? number,
    Object? name,
    Object? first,
    Object? last,
  ) {
    final from = _loose(first);
    final to = _loose(last);
    final title = name is String ? sanitize(name) : '';
    if (from == null || to == null || title.isEmpty) return null;
    return HadithSection(
      number: _loose(number) ?? 0,
      name: title,
      first: from,
      last: to,
    );
  }

  static int? _loose(Object? value) => switch (value) {
    final num n => n.toInt(),
    final String s => int.tryParse(s),
    _ => null,
  };

  static final RegExp _tags = RegExp('<[^>]*>');
  static final RegExp _spaces = RegExp(r'\s+');

  static String sanitize(String raw) =>
      raw.replaceAll(_tags, '').replaceAll(_spaces, ' ').trim();
}
