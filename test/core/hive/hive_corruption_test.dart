import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
// The independent Hive instance below writes a box the app cannot decode.
// ignore: implementation_imports
import 'package:hive/src/hive_impl.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/hive/hive_box_opener.dart';
import 'package:namaz_vakti/core/hive/hive_service.dart';

import '../../helpers/hive_test_env.dart';

/// A value whose adapter (typeId 200) is unknown to the app's Hive.
class _Poison {}

class _PoisonAdapter extends TypeAdapter<_Poison> {
  @override
  final int typeId = 200;

  @override
  _Poison read(BinaryReader reader) => _Poison();

  @override
  void write(BinaryWriter writer, _Poison obj) {}
}

/// Writes [name] in the test directory with a frame the app cannot read,
/// alongside a legitimate `keep` entry.
Future<void> _poisonBox(String path, String name) async {
  final other = HiveImpl()
    ..init(path)
    ..registerAdapter(_PoisonAdapter());
  final box = await other.openBox<Object>(name);
  await box.put('keep', 'user value');
  await box.put('poison', _Poison());
  await other.close();
}

/// Runs [body] while absorbing the uncaught errors Hive 2 emits when a box
/// fails to open: its internal opening future is never listened to, and the
/// unawaited close of the failed box may race on the `.lock` file.
Future<T> _withHiveZoneErrors<T>(Future<T> Function() body) {
  final completer = Completer<T>();
  runZonedGuarded(
    () => unawaited(
      body().then(completer.complete, onError: completer.completeError),
    ),
    (error, _) {
      if (error is! HiveError && error is! FileSystemException) throw error;
    },
  );
  return completer.future;
}

Matcher _storageError(AppErrorCode code) =>
    isA<StorageException>().having((e) => e.code, 'code', code);

void main() {
  final hive = HiveTestEnv();
  setUp(hive.setUp);
  tearDown(hive.tearDown);

  group('DEF-18: corrupted Hive boxes at startup', () {
    test('a poisoned box really fails to open (test precondition)', () async {
      await _poisonBox(hive.directory.path, 'quran_cache');
      await expectLater(
        _withHiveZoneErrors(() => Hive.openBox<String>('quran_cache')),
        throwsA(isA<HiveError>()),
      );
    });

    test(
      'DEF-18: a corrupted cache box is deleted and reopened empty',
      () async {
        await _poisonBox(hive.directory.path, 'quran_cache');

        final box = await _withHiveZoneErrors(
          () => HiveBoxOpener.cache<String>('quran_cache'),
        );

        expect(box.isOpen, isTrue);
        expect(box.isEmpty, isTrue);
        await box.put('chapters', '[]');
        expect(box.get('chapters'), '[]');
      },
    );

    test('DEF-18: a corrupted user-data box is never deleted', () async {
      await _poisonBox(hive.directory.path, 'hadith_favorites');

      await expectLater(
        _withHiveZoneErrors(
          () => HiveBoxOpener.userData<String>('hadith_favorites'),
        ),
        throwsA(_storageError(AppErrorCode.hiveBoxUnreadable)),
      );

      // The file is still there: an app able to decode it reads it back.
      final reader = HiveImpl()
        ..init(hive.directory.path)
        ..registerAdapter(_PoisonAdapter());
      final box = await reader.openBox<Object>('hadith_favorites');
      expect(box.get('keep'), 'user value');
      await reader.close();
    });

    test(
      'DEF-18: startup survives corrupted caches and keeps user data',
      () async {
        await _poisonBox(hive.directory.path, 'quran_cache');
        await _poisonBox(hive.directory.path, 'hadith_cache');
        final progress = await Hive.openBox<String>('hadith_progress');
        await progress.put('bukhari', '42');
        await progress.close();

        await _withHiveZoneErrors(HiveService.openBoxes);

        expect(HiveService.quranCacheBox.get('keep'), isNull);
        expect(await HiveService.hadithCacheBox.get('keep'), isNull);
        expect(HiveService.hadithProgressBox.get('bukhari'), '42');
      },
    );

    test('healthy boxes open unchanged', () async {
      final box = await Hive.openBox<String>('hadith_cache');
      await box.put('eng-bukhari', '{}');
      await box.close();

      final reopened = await HiveBoxOpener.cache<String>('hadith_cache');
      expect(reopened.get('eng-bukhari'), '{}');
    });
  });
}
