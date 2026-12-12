import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/application/favorites_notifier.dart';
import 'package:namaz_vakti/features/quran/application/last_read_notifier.dart';
import 'package:namaz_vakti/features/quran/application/quran_reading_prefs_notifier.dart';
import 'package:namaz_vakti/features/quran/data/quran_cache_store.dart';
import 'package:namaz_vakti/features/quran/data/quran_codec.dart';

import '../../../helpers/fake_quran.dart';

void main() {
  late InMemoryQuranCacheStore store;
  late ProviderContainer container;

  setUp(() {
    store = InMemoryQuranCacheStore();
    container = ProviderContainer(
      overrides: [quranCacheStoreProvider.overrideWithValue(store)],
    );
  });

  tearDown(() => container.dispose());

  List<dynamic> stored() => jsonDecode(store.values['favorites']!) as List;

  test('DEF-06: favorite stores current-language translation', () async {
    final verse = QuranCodec.verse(verseJson(2, 255))!;
    await container
        .read(favoritesProvider.notifier)
        .toggle(verse: verse, surahName: 'Al-Baqarah', lang: 'fr');

    final saved = stored().single as Map;
    expect(saved['trText'], 'fr 2:255');
    expect(saved['lang'], 'fr');
    expect(container.read(favoritesProvider).single.translation, 'fr 2:255');
  });

  test(
    'TX-07: toggling twice removes it; restore puts it back in place',
    () async {
      final notifier = container.read(favoritesProvider.notifier);
      final first = QuranCodec.verse(verseJson(1, 1))!;
      final second = QuranCodec.verse(verseJson(2, 255))!;
      await notifier.toggle(verse: first, surahName: 'A', lang: 'tr');
      await notifier.toggle(verse: second, surahName: 'B', lang: 'tr');
      final removed = container.read(favoritesProvider).first;
      await notifier.remove('1:1');
      expect(stored(), hasLength(1));
      await notifier.restore(removed, 0);
      expect(container.read(favoritesProvider).map((f) => f.verseKey), [
        '1:1',
        '2:255',
      ]);
      await notifier.toggle(verse: second, surahName: 'B', lang: 'tr');
      expect(container.read(favoritesProvider).map((f) => f.verseKey), ['1:1']);
    },
  );

  test('legacy favourites without lang are read as Turkish and rewritten', () {
    store.values['favorites'] = jsonEncode([
      {
        'surahId': 1,
        'surahName': 'Al-Fatihah',
        'verseNumber': 1,
        'verseKey': '1:1',
        'arabic': 'بِسْمِ',
        'trText': 'Rahmân',
      },
      {'surahId': 1, 'verseNumber': 1, 'verseKey': '1:1'},
    ]);
    final favorites = container.read(favoritesProvider);
    expect(favorites.single.lang, 'tr');
    expect((stored().single as Map)['lang'], 'tr');
  });

  test('last read: opening then scrolling saves the verse', () async {
    final notifier = container.read(lastReadProvider.notifier);
    await notifier.open(surahId: 2, surahName: 'Al-Baqarah', verseNumber: 1);
    await notifier.updateVerse(255);
    final saved = jsonDecode(store.values['last_read']!) as Map;
    expect(saved['verseNumber'], 255);
    expect(saved['verseIndex'], 254);
    expect(container.read(lastReadProvider)?.verseNumber, 255);
  });

  test('Arabic size persists in steps of 2 within 16–40', () async {
    store.values['arabic_font_size'] = '38.0';
    final notifier = container.read(arabicFontSizeProvider.notifier);
    await notifier.increase();
    await notifier.increase();
    expect(container.read(arabicFontSizeProvider), 40);
    expect(store.values['arabic_font_size'], '40.0');
    expect(container.read(translationFontSizeProvider), 22);
  });
}
