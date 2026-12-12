import 'audio_catalog.dart';

/// Offline surah downloads, pure rules (PRD M11, §5.13, INV-11).

/// Free space kept on top of the files of a batch (PRD §5.13).
const int downloadStorageMarginBytes = 50 * 1024 * 1024;

/// Below this size a file is never a complete recitation (INV-11).
const int minAudioFileBytes = 1024;

/// How many leading bytes are enough to recognise an MP3 (INV-11).
const int audioHeaderBytes = 4096;

/// Native queue polling period, only while useful (DEF-15).
const Duration downloadPollInterval = Duration(milliseconds: 700);

/// Space a batch needs: `Σ file_size + 50 MiB` (PRD §5.13).
int requiredStorage(Iterable<int> fileSizes) =>
    fileSizes.fold<int>(0, (sum, size) => sum + (size > 0 ? size : 0)) +
    downloadStorageMarginBytes;

/// Accepts an ID3 tag or an MPEG audio frame sync near the start of a file —
/// more reliable than the stale sizes the chapter-recitation API sometimes
/// returns, and enough to reject an HTML error page.
bool hasMp3Signature(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0x49 &&
      bytes[1] == 0x44 &&
      bytes[2] == 0x33) {
    return true;
  }
  for (var index = 0; index + 1 < bytes.length; index++) {
    if (bytes[index] == 0xff && (bytes[index + 1] & 0xe0) == 0xe0) return true;
  }
  return false;
}

/// A file counts as downloaded only when complete and valid (INV-11).
bool isValidAudioFile({required int size, required List<int> header}) =>
    size >= minAudioFileBytes && hasMp3Signature(header);

/// Total bytes of the downloaded files `{chapterId: size}`.
int storageUsed(Map<int, int> downloaded) =>
    downloaded.values.fold<int>(0, (sum, size) => sum + size);

/// The filter chips of the downloads screen.
enum DownloadFilter { all, downloaded, notDownloaded }

/// Tracks shown under [filter], in surah order.
List<FullSurahTrack> filterDownloadTracks(
  List<FullSurahTrack> tracks,
  DownloadFilter filter,
  Set<int> downloaded,
) => switch (filter) {
  DownloadFilter.all => tracks,
  DownloadFilter.downloaded =>
    tracks.where((t) => downloaded.contains(t.chapterId)).toList(),
  DownloadFilter.notDownloaded =>
    tracks.where((t) => !downloaded.contains(t.chapterId)).toList(),
};

/// Surahs « select visible » may tick: available and not yet downloaded.
Set<int> selectableChapters(
  Iterable<FullSurahTrack> visible,
  Set<int> downloaded,
) => {
  for (final track in visible)
    if (track.isAvailable && !downloaded.contains(track.chapterId))
      track.chapterId,
};

/// Bytes of the selected surahs, as estimated by the catalogue.
int selectionBytes(List<FullSurahTrack> tracks, Set<int> selected) => tracks
    .where((t) => selected.contains(t.chapterId))
    .fold<int>(0, (sum, t) => sum + t.fileSize);

/// Storage figure: `0 MB`, `8.4 MB`, `120 MB`, `1.2 GB`.
String formatStorageSize(int bytes) {
  if (bytes <= 0) return '0 MB';
  final megabytes = bytes / (1024 * 1024);
  if (megabytes < 1024) {
    return '${megabytes.toStringAsFixed(megabytes >= 10 ? 0 : 1)} MB';
  }
  return '${(megabytes / 1024).toStringAsFixed(1)} GB';
}
