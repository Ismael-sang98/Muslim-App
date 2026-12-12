import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/time/clock.dart';
import 'package:namaz_vakti/features/hadith/application/hadith_browse_notifiers.dart';
import 'package:namaz_vakti/features/hadith/application/hadith_edition_notifier.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_api.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_cache_store.dart';
import 'package:namaz_vakti/features/hadith/data/hadith_user_data_repository.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';

import '../../../helpers/fake_clock.dart';
import '../../../helpers/fake_hadith.dart';

void main() {
  late FakeHadithApi api;
  late InMemoryHadithUserData userData;
  late ProviderContainer container;

  setUp(() {
    api = FakeHadithApi({
      // 400 texts, two of them empty: 398 readable items.
      'tur-bukhari': hadithPayload('Sahih-i Buhari', [
        for (var i = 1; i <= 400; i++) i == 3 || i == 7 ? '' : 'Hadis $i',
      ]),
    });
    userData = InMemoryHadithUserData();
    container = ProviderContainer(
      overrides: [
        hadithApiProvider.overrideWithValue(api),
        hadithCacheStoreProvider.overrideWithValue(InMemoryHadithCacheStore()),
        hadithUserDataRepositoryProvider.overrideWithValue(userData),
        hadithLanguageProvider.overrideWithValue('tr'),
        clockProvider.overrideWithValue(FixedClock().call),
      ],
    );
  });
  tearDown(() => container.dispose());

  test(
    'daily hadith: Bukhari of the language, item 344 on 2026-12-11',
    () async {
      final daily = await container.read(dailyHadithProvider.future);
      // items skip numbers 3 and 7; items[344] is hadith 347.
      expect(daily?.hadith.number, 347);
      expect(daily?.collectionName, 'Sahih-i Buhari');
    },
  );

  test(
    'a failed refresh keeps the edition shown and returns the error',
    () async {
      const key = (lang: 'tr', collection: 'bukhari');
      final subscription = container.listen(
        hadithEditionProvider(key),
        (_, _) {},
      );
      addTearDown(subscription.close);
      final view = await container.read(hadithEditionProvider(key).future);
      expect(view.index.hadiths, hasLength(398));

      api.failure = const ApiException(AppErrorCode.netOffline);
      final error = await container
          .read(hadithEditionProvider(key).notifier)
          .refresh();

      expect(error, isA<ApiException>());
      expect(container.read(hadithEditionProvider(key)).value, same(view));
    },
  );

  test('a download reports its progress per edition key (ADR 0008)', () async {
    const key = (lang: 'tr', collection: 'bukhari');
    api
      ..progress = [(25, 100), (25, 100), (99, -1)]
      ..gate = Completer<void>();
    final progress = <HadithDownloadStatus?>[];
    final watch = container.listen(
      hadithDownloadProgressProvider(key),
      (_, next) => progress.add(next),
      fireImmediately: true,
    );
    addTearDown(watch.close);
    final edition = container.listen(hadithEditionProvider(key), (_, _) {});
    addTearDown(edition.close);
    await Future<void>.delayed(Duration.zero);

    // Duplicate reports are dropped; an unknown total is indeterminate.
    expect(progress, [null, (fraction: 0.25), (fraction: null)]);
    api.gate!.complete();
    await container.read(hadithEditionProvider(key).future);
  });

  test('font size steps by one within 12–22', () {
    final notifier = container.read(hadithFontSizeProvider.notifier);
    for (var i = 0; i < 20; i++) {
      notifier.increase();
    }
    expect(container.read(hadithFontSizeProvider), 22);
    for (var i = 0; i < 20; i++) {
      notifier.decrease();
    }
    expect(container.read(hadithFontSizeProvider), 12);
  });

  test('favourites toggle under their own edition', () async {
    const favorite = HadithFavorite(
      edition: 'eng-qudsi',
      collectionName: 'Qudsi',
      number: 4,
      text: 'T',
    );
    final notifier = container.read(hadithFavoritesProvider.notifier);
    await notifier.toggle(favorite);
    expect(container.read(hadithFavoritesProvider), [favorite]);
    await notifier.toggle(favorite);
    expect(container.read(hadithFavoritesProvider), isEmpty);
  });

  test('progress is saved per collection', () async {
    await container.read(hadithProgressProvider('muslim').notifier).save(9);
    expect(container.read(hadithProgressProvider('muslim')), 9);
    expect(container.read(hadithProgressProvider('bukhari')), isNull);
    expect(userData.read, {'muslim': 9});
  });
}
