import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/audio/full_surah_resume_data.dart';

void main() {
  group('Quran full-surah listening bookmark', () {
    test('round-trips the last reciter, surah and exact position', () {
      const bookmark = FullSurahResumeData(
        reciterId: 7,
        chapterId: 36,
        surahName: 'Ya-Sin',
        reciterName: 'Reciter',
        positionMilliseconds: 754000,
        durationMilliseconds: 1200000,
        updatedAtMilliseconds: 42,
      );

      final restored = FullSurahResumeData.decode(bookmark.encode());

      expect(restored?.reciterId, 7);
      expect(restored?.chapterId, 36);
      expect(restored?.position, const Duration(minutes: 12, seconds: 34));
      expect(restored?.duration, const Duration(minutes: 20));
    });

    test('rejects malformed bookmarks and clamps an invalid position', () {
      expect(FullSurahResumeData.decode('{broken'), isNull);
      expect(
        FullSurahResumeData.decode(
          '{"reciter_id":7,"chapter_id":115,"position_ms":1}',
        ),
        isNull,
      );
      final restored = FullSurahResumeData.decode(
        '{"reciter_id":7,"chapter_id":2,"position_ms":9000,'
        '"duration_ms":5000}',
      );
      expect(restored?.position, const Duration(seconds: 5));
    });
  });
}
