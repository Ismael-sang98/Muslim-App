import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/download_rules.dart';

/// Complete-surah files in the app's private, persistent area:
/// `{support}/quran_audio/{reciterId}/{NNN}.mp3` (PRD M11.5). Only the native
/// worker writes them (`.part` then rename, INV-11); Dart reads and deletes.
class SurahAudioFiles {
  SurahAudioFiles({Future<Directory> Function()? root})
    : _root = root ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _root;
  Future<Directory>? _support;

  /// Playable path, `null` when absent or not a valid MP3 (INV-11).
  Future<String?> pathOf(int reciterId, int chapterId) async {
    final file = await _audioFile(reciterId, chapterId);
    if (!await file.exists()) return null;
    final size = await file.length();
    if (size < minAudioFileBytes) return null;
    final header = await file
        .openRead(0, audioHeaderBytes)
        .fold<List<int>>(<int>[], (bytes, chunk) => bytes..addAll(chunk));
    return isValidAudioFile(size: size, header: header) ? file.path : null;
  }

  /// `{chapterId: size}` of the complete files of [reciterId].
  Future<Map<int, int>> downloadedFiles(int reciterId) async {
    final directory = await _reciterDirectory(reciterId);
    if (!await directory.exists()) return const {};
    final files = <int, int>{};
    await for (final entity in directory.list()) {
      if (entity is! File || !entity.path.endsWith('.mp3')) continue;
      final name = entity.uri.pathSegments.last.replaceFirst('.mp3', '');
      final chapterId = int.tryParse(name);
      if (chapterId == null || chapterId < 1 || chapterId > 114) continue;
      final size = await entity.length();
      if (size >= minAudioFileBytes) files[chapterId] = size;
    }
    return files;
  }

  Future<void> delete(int reciterId, int chapterId) async {
    final file = await _audioFile(reciterId, chapterId);
    final partial = File('${file.path}.part');
    if (await file.exists()) await file.delete();
    if (await partial.exists()) await partial.delete();
  }

  Future<void> deleteAll(int reciterId) async {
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
    final support = await (_support ??= _root());
    return Directory('${support.path}/quran_audio/$reciterId');
  }
}
