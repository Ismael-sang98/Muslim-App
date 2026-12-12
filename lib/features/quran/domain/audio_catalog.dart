import 'surah.dart';

/// Reciter of complete surahs (GLOSSARY `chapterReciter`).
class ChapterReciter {
  const ChapterReciter({required this.id, required this.name});

  final int id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is ChapterReciter && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Reciter of the verse-by-verse mode (GLOSSARY `verseReciter`).
class VerseReciter {
  const VerseReciter({required this.id, required this.name, this.style = ''});

  final int id;
  final String name;
  final String style;
}

/// One complete-surah MP3 of a reciter (quran.com Q5).
class ChapterAudioFile {
  const ChapterAudioFile({
    required this.chapterId,
    required this.url,
    this.fileSize = 0,
    this.format = 'mp3',
  });

  final int chapterId;
  final String url;
  final int fileSize;
  final String format;
}

/// A surah of the full-surah mode; [url] is `null` when the reciter has
/// no recording of it (`AUDIO_UNAVAILABLE`).
class FullSurahTrack {
  const FullSurahTrack({
    required this.chapterId,
    required this.name,
    required this.arabicName,
    required this.url,
    this.fileSize = 0,
    this.format = 'mp3',
  });

  final int chapterId;
  final String name;
  final String arabicName;
  final String? url;
  final int fileSize;
  final String format;

  bool get isAvailable => url?.isNotEmpty ?? false;
}

/// The 114 tracks of a reciter, in surah order: each surah gets its file
/// when there is one.
List<FullSurahTrack> fullSurahTracks(
  List<Surah> surahs,
  List<ChapterAudioFile> files,
) {
  final byChapter = {for (final file in files) file.chapterId: file};
  return [
    for (final surah in surahs)
      FullSurahTrack(
        chapterId: surah.id,
        name: surah.nameSimple,
        arabicName: surah.nameArabic,
        url: byChapter[surah.id]?.url,
        fileSize: byChapter[surah.id]?.fileSize ?? 0,
        format: byChapter[surah.id]?.format ?? 'mp3',
      ),
  ];
}
