import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

/// Stores complete-surah audio in the application's private, persistent area.
///
/// Files are first written with a `.part` suffix and only become playable after
/// the download has completed and passed a basic size check.
class FullSurahDownloadService {
  final Dio _dio;
  Future<Directory>? _supportDirectory;

  FullSurahDownloadService({Dio? dio}) : _dio = dio ?? Dio();

  Future<String?> downloadedPath({
    required int reciterId,
    required int chapterId,
  }) async {
    final file = await _audioFile(reciterId, chapterId);
    if (!await file.exists()) return null;
    final size = await file.length();
    if (size > 0) return file.path;
    await file.delete();
    return null;
  }

  Future<String> download({
    required int reciterId,
    required int chapterId,
    required String url,
    required CancelToken cancelToken,
    required ProgressCallback onProgress,
  }) async {
    final destination = await _audioFile(reciterId, chapterId);
    final directory = destination.parent;
    await directory.create(recursive: true);

    final partial = File('${destination.path}.part');
    if (await partial.exists()) await partial.delete();

    try {
      await _dio.download(
        url,
        partial.path,
        cancelToken: cancelToken,
        deleteOnError: true,
        onReceiveProgress: onProgress,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 20),
        ),
      );

      final downloadedSize = await partial.length();
      final header = await partial
          .openRead(0, 4096)
          .fold<List<int>>(<int>[], (bytes, chunk) => bytes..addAll(chunk));
      if (downloadedSize < 1024 || !hasMp3Signature(header)) {
        throw const FileSystemException('Incomplete Quran audio download');
      }

      if (await destination.exists()) await destination.delete();
      await partial.rename(destination.path);
      return destination.path;
    } catch (_) {
      if (await partial.exists()) await partial.delete();
      rethrow;
    }
  }

  Future<void> delete({required int reciterId, required int chapterId}) async {
    final file = await _audioFile(reciterId, chapterId);
    final partial = File('${file.path}.part');
    if (await file.exists()) await file.delete();
    if (await partial.exists()) await partial.delete();
  }

  Future<Map<int, int>> downloadedFiles({required int reciterId}) async {
    final directory = await _reciterDirectory(reciterId);
    if (!await directory.exists()) return const {};

    final files = <int, int>{};
    await for (final entity in directory.list()) {
      if (entity is! File || !entity.path.endsWith('.mp3')) continue;
      final fileName = entity.uri.pathSegments.last;
      final chapterId = int.tryParse(fileName.replaceFirst('.mp3', ''));
      if (chapterId == null || chapterId < 1 || chapterId > 114) continue;
      final size = await entity.length();
      if (size > 0) files[chapterId] = size;
    }
    return files;
  }

  Future<void> deleteAll({required int reciterId}) async {
    final directory = await _reciterDirectory(reciterId);
    if (!await directory.exists()) return;
    await for (final entity in directory.list()) {
      if (entity is File &&
          (entity.path.endsWith('.mp3') || entity.path.endsWith('.part'))) {
        await entity.delete();
      }
    }
  }

  Future<File> _audioFile(int reciterId, int chapterId) async {
    final directory = await _reciterDirectory(reciterId);
    final chapter = chapterId.toString().padLeft(3, '0');
    return File('${directory.path}/$chapter.mp3');
  }

  Future<Directory> _reciterDirectory(int reciterId) async {
    final supportDirectory = await (_supportDirectory ??=
        getApplicationSupportDirectory());
    return Directory('${supportDirectory.path}/quran_audio/$reciterId');
  }
}

/// Accepts an ID3 tag or an MPEG audio frame sync near the start of a file.
/// This is more reliable than the stale file sizes sometimes returned by the
/// chapter-recitation API.
bool hasMp3Signature(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0x49 &&
      bytes[1] == 0x44 &&
      bytes[2] == 0x33) {
    return true;
  }
  for (var index = 0; index + 1 < bytes.length; index++) {
    if (bytes[index] == 0xff && (bytes[index + 1] & 0xe0) == 0xe0) {
      return true;
    }
  }
  return false;
}
