import '../../../core/api/quran_audio_url.dart';
import '../domain/audio_catalog.dart';

/// quran.com audio payloads (docs/02 §3.3 Q4–Q7) to domain values; entries
/// without a usable id or URL are dropped.
abstract final class QuranAudioCodec {
  /// Q4 `reciters[]` (or the `/audio/qaris` fallback): `translated_name.name`
  /// first, then `name`.
  static List<ChapterReciter> chapterReciters(List<Map<String, dynamic>> raw) {
    final reciters = <ChapterReciter>[];
    for (final json in raw) {
      final id = _id(json['id']);
      if (id == null) continue;
      final translated = json['translated_name'];
      final translatedName = translated is Map ? translated['name'] : null;
      final name = translatedName is String && translatedName.isNotEmpty
          ? translatedName
          : json['name'];
      reciters.add(ChapterReciter(id: id, name: name is String ? name : ''));
    }
    return reciters;
  }

  /// Q5 `audio_files[]`, keeping surahs 1–114 with a URL.
  static List<ChapterAudioFile> chapterAudioFiles(
    List<Map<String, dynamic>> raw,
  ) {
    final files = <ChapterAudioFile>[];
    for (final json in raw) {
      final chapterId = _id(json['chapter_id']);
      // Absolute in practice; normalised to https like verse audio (SEC-11).
      final url = verseAudioUrl(json['audio_url']);
      if (chapterId == null || chapterId > 114) continue;
      if (url == null) continue;
      final size = json['file_size'];
      final format = json['format'];
      files.add(
        ChapterAudioFile(
          chapterId: chapterId,
          url: url,
          fileSize: size is num ? size.toInt() : 0,
          format: format is String && format.isNotEmpty ? format : 'mp3',
        ),
      );
    }
    return files;
  }

  /// Q6 `recitations[]`.
  static List<VerseReciter> verseReciters(List<Map<String, dynamic>> raw) => [
    for (final json in raw)
      if (_id(json['id']) case final id?)
        VerseReciter(
          id: id,
          name: json['reciter_name'] is String
              ? json['reciter_name'] as String
              : '',
          style: json['style'] is String ? json['style'] as String : '',
        ),
  ];

  static int? _id(Object? value) {
    final id = value is num ? value.toInt() : null;
    return id != null && id > 0 ? id : null;
  }
}
