import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_user_data_repository.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';

import '../../../helpers/hive_test_env.dart';

void main() {
  final hive = HiveTestEnv();
  late Box<String> favorites;
  late Box<String> progress;
  late HadithUserDataRepository repository;

  setUp(() async {
    await hive.setUp();
    favorites = await Hive.openBox<String>('hadith_favorites');
    progress = await Hive.openBox<String>('hadith_progress');
    repository = HadithUserDataRepository(favorites, progress);
  });
  tearDown(hive.tearDown);

  const turkish = HadithFavorite(
    edition: 'tur-bukhari',
    collectionName: 'Sahih-i Buhari',
    number: 5,
    text: 'Metin',
  );
  const english = HadithFavorite(
    edition: 'eng-qudsi',
    collectionName: 'Forty Hadith Qudsi',
    number: 2,
    text: 'Text',
    grade: 'Sahih',
  );

  test('toggle saves under "{edition}#{number}", then removes', () async {
    await repository.toggle(turkish);
    expect(favorites.get('tur-bukhari#5'), jsonEncode(turkish.toJson()));
    expect(repository.isFavorite('tur-bukhari', 5), isTrue);

    await repository.toggle(turkish);
    expect(favorites.isEmpty, isTrue);
  });

  test('mixed editions are kept apart, sorted by edition then number', () {
    return Future(() async {
      await repository.toggle(turkish);
      await repository.toggle(english);
      await repository.toggle(
        const HadithFavorite(
          edition: 'tur-bukhari',
          collectionName: 'Sahih-i Buhari',
          number: 1,
          text: 'İlk',
        ),
      );
      expect(repository.favorites().map((f) => f.key), [
        'eng-qudsi#2',
        'tur-bukhari#1',
        'tur-bukhari#5',
      ]);
      // Same number, other edition: a different favourite.
      expect(repository.isFavorite('eng-bukhari', 5), isFalse);
    });
  });

  test(
    'legacy entries are read; unreadable ones skipped, not deleted',
    () async {
      await favorites.put('tur-muslim#3', jsonEncode(turkish.toJson()));
      await favorites.put('broken', '{oops');

      expect(repository.favorites(), [turkish]);
      expect(favorites.get('broken'), '{oops');
    },
  );

  test('progress is stored per collection as a number string', () async {
    expect(repository.progress('bukhari'), isNull);
    await repository.saveProgress('bukhari', 42);
    expect(progress.get('bukhari'), '42');
    expect(repository.progress('bukhari'), 42);
    await progress.put('muslim', 'x');
    expect(repository.progress('muslim'), isNull);
  });
}
