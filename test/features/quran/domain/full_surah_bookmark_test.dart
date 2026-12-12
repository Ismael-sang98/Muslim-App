import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/domain/full_surah_bookmark.dart';

void main() {
  FullSurahResumeBookmark bookmark({
    Duration position = const Duration(minutes: 12, seconds: 34),
    Duration? duration = const Duration(minutes: 20),
  }) => FullSurahResumeBookmark(
    reciterId: 7,
    chapterId: 36,
    surahName: 'Ya-Sin',
    reciterName: 'Reciter',
    position: position,
    duration: duration,
    updatedAtMilliseconds: 42,
  );

  group('FullSurahResumeBookmark (docs/04 §3.3)', () {
    test('round-trips reciter, surah and exact position through JSON', () {
      final json = jsonDecode(jsonEncode(bookmark().toJson()));
      final restored = FullSurahResumeBookmark.fromJson(json);
      expect(restored?.reciterId, 7);
      expect(restored?.chapterId, 36);
      expect(restored?.surahName, 'Ya-Sin');
      expect(restored?.reciterName, 'Reciter');
      expect(restored?.position, const Duration(minutes: 12, seconds: 34));
      expect(restored?.duration, const Duration(minutes: 20));
      expect(restored?.updatedAtMilliseconds, 42);
    });

    test('keeps the v1 keys', () {
      expect(bookmark().toJson().keys, [
        'reciter_id',
        'chapter_id',
        'surah_name',
        'reciter_name',
        'position_ms',
        'duration_ms',
        'updated_at_ms',
      ]);
    });

    test('rejects a reciter ≤ 0 and a surah outside 1–114', () {
      expect(FullSurahResumeBookmark.fromJson('broken'), isNull);
      expect(
        FullSurahResumeBookmark.fromJson({'reciter_id': 0, 'chapter_id': 2}),
        isNull,
      );
      expect(
        FullSurahResumeBookmark.fromJson({'reciter_id': 7, 'chapter_id': 0}),
        isNull,
      );
      expect(
        FullSurahResumeBookmark.fromJson({'reciter_id': 7, 'chapter_id': 115}),
        isNull,
      );
      expect(
        FullSurahResumeBookmark.fromJson({'reciter_id': 7, 'chapter_id': 114}),
        isNotNull,
      );
    });

    test('clamps the position into [0, duration]', () {
      final past = FullSurahResumeBookmark.fromJson({
        'reciter_id': 7,
        'chapter_id': 2,
        'position_ms': 9000,
        'duration_ms': 5000,
      });
      expect(past?.position, const Duration(seconds: 5));
      final negative = bookmark(position: const Duration(seconds: -4));
      expect(negative.position, Duration.zero);
      final unknown = bookmark(duration: null);
      expect(unknown.duration, Duration.zero);
      expect(unknown.position, const Duration(minutes: 12, seconds: 34));
    });

    test('withPosition keeps the known duration when the new one is null', () {
      final moved = bookmark().withPosition(
        position: const Duration(minutes: 30),
        duration: null,
        updatedAtMilliseconds: 99,
      );
      expect(moved.duration, const Duration(minutes: 20));
      expect(moved.position, const Duration(minutes: 20));
      expect(moved.updatedAtMilliseconds, 99);
    });

    test('progress is the listened share, 0 without duration', () {
      expect(
        bookmark(
          position: const Duration(minutes: 5),
          duration: const Duration(minutes: 20),
        ).progress,
        0.25,
      );
      expect(bookmark(duration: null).progress, 0);
      expect(bookmark().isFor(7, 36), isTrue);
      expect(bookmark().isFor(7, 37), isFalse);
    });
  });
}
