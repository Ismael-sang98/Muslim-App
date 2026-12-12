import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/utils/quran_cache_utils.dart';

void main() {
  group('surah LRU (PRD §5.12)', () {
    test('writing 1..19 evicts surah 1', () {
      var order = <int>[];
      for (var id = 1; id <= 19; id++) {
        order = boundedSurahCacheOrder(order, accessedChapterId: id);
      }
      expect(order, hasLength(18));
      expect(order, isNot(contains(1)));
      expect(order.first, 2);
    });

    test('then reading 2 and writing 20 evicts surah 3', () {
      var order = [for (var id = 2; id <= 19; id++) id];
      order = boundedSurahCacheOrder(order, accessedChapterId: 2);
      order = boundedSurahCacheOrder(order, accessedChapterId: 20);
      expect(order, isNot(contains(3)));
      expect(order, contains(2));
      expect(order.last, 20);
    });

    test('drops invalid ids and duplicates', () {
      expect(boundedSurahCacheOrder([0, 5, 'x', 5, 115, 7]), [5, 7]);
    });
  });
}
