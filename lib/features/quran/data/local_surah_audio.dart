import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/full_surah_download_service.dart';

/// Complete-surah files already on the device (INV-11), as the player
/// needs them. The download side is rebuilt in slice 9.
abstract interface class LocalSurahAudio {
  /// Playable path of a downloaded surah, `null` when absent.
  Future<String?> pathOf(int reciterId, int chapterId);

  /// Surahs of [reciterId] downloaded on this device.
  Future<Set<int>> downloadedChapters(int reciterId);
}

class FileLocalSurahAudio implements LocalSurahAudio {
  const FileLocalSurahAudio(this._service);

  final FullSurahDownloadService _service;

  @override
  Future<String?> pathOf(int reciterId, int chapterId) =>
      _service.downloadedPath(reciterId: reciterId, chapterId: chapterId);

  @override
  Future<Set<int>> downloadedChapters(int reciterId) async =>
      (await _service.downloadedFiles(reciterId: reciterId)).keys.toSet();
}

final fullSurahDownloadServiceProvider = Provider<FullSurahDownloadService>(
  (_) => FullSurahDownloadService(),
);

final localSurahAudioProvider = Provider<LocalSurahAudio>(
  (ref) => FileLocalSurahAudio(ref.watch(fullSurahDownloadServiceProvider)),
);
