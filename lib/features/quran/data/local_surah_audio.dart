import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'surah_audio_files.dart';

/// Complete-surah files already on the device (INV-11), as the player
/// needs them.
abstract interface class LocalSurahAudio {
  /// Playable path of a downloaded surah, `null` when absent.
  Future<String?> pathOf(int reciterId, int chapterId);

  /// Surahs of [reciterId] downloaded on this device.
  Future<Set<int>> downloadedChapters(int reciterId);
}

class FileLocalSurahAudio implements LocalSurahAudio {
  const FileLocalSurahAudio(this._files);

  final SurahAudioFiles _files;

  @override
  Future<String?> pathOf(int reciterId, int chapterId) =>
      _files.pathOf(reciterId, chapterId);

  @override
  Future<Set<int>> downloadedChapters(int reciterId) async =>
      (await _files.downloadedFiles(reciterId)).keys.toSet();
}

final surahAudioFilesProvider = Provider<SurahAudioFiles>(
  (_) => SurahAudioFiles(),
);

final localSurahAudioProvider = Provider<LocalSurahAudio>(
  (ref) => FileLocalSurahAudio(ref.watch(surahAudioFilesProvider)),
);
