import 'dart:convert';

/// Persistent bookmark for the separate full-surah audio player.
class FullSurahResumeData {
  final int reciterId;
  final int chapterId;
  final String surahName;
  final String reciterName;
  final int positionMilliseconds;
  final int durationMilliseconds;
  final int updatedAtMilliseconds;

  const FullSurahResumeData({
    required this.reciterId,
    required this.chapterId,
    required this.surahName,
    required this.reciterName,
    required this.positionMilliseconds,
    required this.durationMilliseconds,
    required this.updatedAtMilliseconds,
  });

  Duration get position => Duration(milliseconds: positionMilliseconds);

  Duration get duration => Duration(milliseconds: durationMilliseconds);

  FullSurahResumeData copyWithPosition({
    required Duration position,
    required Duration? duration,
  }) {
    final safeDuration = duration == null || duration.isNegative
        ? durationMilliseconds
        : duration.inMilliseconds;
    final rawPosition = position.isNegative ? 0 : position.inMilliseconds;
    final safePosition = safeDuration > 0 && rawPosition > safeDuration
        ? safeDuration
        : rawPosition;
    return FullSurahResumeData(
      reciterId: reciterId,
      chapterId: chapterId,
      surahName: surahName,
      reciterName: reciterName,
      positionMilliseconds: safePosition,
      durationMilliseconds: safeDuration,
      updatedAtMilliseconds: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'reciter_id': reciterId,
    'chapter_id': chapterId,
    'surah_name': surahName,
    'reciter_name': reciterName,
    'position_ms': positionMilliseconds,
    'duration_ms': durationMilliseconds,
    'updated_at_ms': updatedAtMilliseconds,
  };

  String encode() => jsonEncode(toJson());

  static FullSurahResumeData? decode(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map) return null;
      final json = Map<String, dynamic>.from(decoded);
      final reciterId = (json['reciter_id'] as num?)?.toInt();
      final chapterId = (json['chapter_id'] as num?)?.toInt();
      if (reciterId == null ||
          reciterId <= 0 ||
          chapterId == null ||
          chapterId < 1 ||
          chapterId > 114) {
        return null;
      }

      final rawDuration = (json['duration_ms'] as num?)?.toInt() ?? 0;
      final duration = rawDuration < 0 ? 0 : rawDuration;
      final rawPosition = (json['position_ms'] as num?)?.toInt() ?? 0;
      final nonNegativePosition = rawPosition < 0 ? 0 : rawPosition;
      final position = duration > 0 && nonNegativePosition > duration
          ? duration
          : nonNegativePosition;
      return FullSurahResumeData(
        reciterId: reciterId,
        chapterId: chapterId,
        surahName: json['surah_name'] as String? ?? '',
        reciterName: json['reciter_name'] as String? ?? '',
        positionMilliseconds: position,
        durationMilliseconds: duration,
        updatedAtMilliseconds: (json['updated_at_ms'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}
