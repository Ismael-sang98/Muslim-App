import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/data/surah_audio_files.dart';

void main() {
  late Directory root;
  late SurahAudioFiles files;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('quran_audio_test');
    files = SurahAudioFiles(root: () async => root);
  });

  tearDown(() => root.delete(recursive: true));

  Future<File> write(String name, List<int> bytes) async {
    final file = File('${root.path}/quran_audio/7/$name');
    await file.parent.create(recursive: true);
    return file.writeAsBytes(bytes);
  }

  test('INV-11: only a complete MP3 is playable', () async {
    await write('001.mp3', [0x49, 0x44, 0x33, ...List.filled(2000, 0)]);
    await write('002.mp3', '<html>${'x' * 2000}</html>'.codeUnits);
    await write('003.mp3', [0x49, 0x44, 0x33]);
    expect(await files.pathOf(7, 1), endsWith('/quran_audio/7/001.mp3'));
    expect(await files.pathOf(7, 2), isNull);
    expect(await files.pathOf(7, 3), isNull);
    expect(await files.pathOf(7, 4), isNull);
  });

  test('lists complete files, ignores .part and stray names', () async {
    await write('001.mp3', List.filled(2048, 0xff));
    await write('002.mp3.part', List.filled(4096, 0xff));
    await write('200.mp3', List.filled(2048, 0xff));
    await write('003.mp3', List.filled(10, 0xff));
    expect(await files.downloadedFiles(7), {1: 2048});
    expect(await files.downloadedFiles(8), isEmpty);
  });

  test('delete removes the file and its .part; deleteAll empties', () async {
    await write('001.mp3', List.filled(2048, 0xff));
    await write('001.mp3.part', List.filled(10, 0xff));
    await write('002.mp3', List.filled(2048, 0xff));
    await files.delete(7, 1);
    expect(
      File('${root.path}/quran_audio/7/001.mp3.part').existsSync(),
      isFalse,
    );
    expect(await files.downloadedFiles(7), {2: 2048});
    await files.deleteAll(7);
    expect(await files.downloadedFiles(7), isEmpty);
  });
}
