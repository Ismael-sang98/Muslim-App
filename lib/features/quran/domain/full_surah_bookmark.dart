/// Last position listened to in the full-surah mode (GLOSSARY
/// `FullSurahResumeBookmark`, key `full_surah_last_listening_v1`).
/// Invariants (docs/04 §3.3): `reciterId > 0`, `chapterId ∈ [1, 114]`,
/// `0 ≤ position ≤ duration` when the duration is known.
class FullSurahResumeBookmark {
  const FullSurahResumeBookmark._({
    required this.reciterId,
    required this.chapterId,
    required this.surahName,
    required this.reciterName,
    required this.positionMilliseconds,
    required this.durationMilliseconds,
    required this.updatedAtMilliseconds,
  });

  /// A bookmark with [position] clamped into `[0, duration]`.
  factory FullSurahResumeBookmark({
    required int reciterId,
    required int chapterId,
    required String surahName,
    required String reciterName,
    required Duration position,
    required Duration? duration,
    required int updatedAtMilliseconds,
  }) {
    final total = _nonNegative(duration?.inMilliseconds ?? 0);
    return FullSurahResumeBookmark._(
      reciterId: reciterId,
      chapterId: chapterId,
      surahName: surahName,
      reciterName: reciterName,
      positionMilliseconds: _clampPosition(position.inMilliseconds, total),
      durationMilliseconds: total,
      updatedAtMilliseconds: updatedAtMilliseconds,
    );
  }

  final int reciterId;
  final int chapterId;
  final String surahName;
  final String reciterName;
  final int positionMilliseconds;
  final int durationMilliseconds;
  final int updatedAtMilliseconds;

  Duration get position => Duration(milliseconds: positionMilliseconds);

  Duration get duration => Duration(milliseconds: durationMilliseconds);

  /// Listened share in `[0, 1]`; 0 while the duration is unknown.
  double get progress => durationMilliseconds <= 0
      ? 0
      : (positionMilliseconds / durationMilliseconds).clamp(0.0, 1.0);

  bool isFor(int reciterId, int chapterId) =>
      this.reciterId == reciterId && this.chapterId == chapterId;

  /// Same track at a new position; an unknown [duration] keeps the old one.
  FullSurahResumeBookmark withPosition({
    required Duration position,
    required Duration? duration,
    required int updatedAtMilliseconds,
  }) => FullSurahResumeBookmark(
    reciterId: reciterId,
    chapterId: chapterId,
    surahName: surahName,
    reciterName: reciterName,
    position: position,
    duration: duration == null || duration.isNegative
        ? this.duration
        : duration,
    updatedAtMilliseconds: updatedAtMilliseconds,
  );

  Map<String, Object> toJson() => {
    'reciter_id': reciterId,
    'chapter_id': chapterId,
    'surah_name': surahName,
    'reciter_name': reciterName,
    'position_ms': positionMilliseconds,
    'duration_ms': durationMilliseconds,
    'updated_at_ms': updatedAtMilliseconds,
  };

  /// `null` when [json] breaks the invariants; out-of-range times are
  /// clamped rather than rejected.
  static FullSurahResumeBookmark? fromJson(Object? json) {
    if (json is! Map) return null;
    final reciterId = _int(json['reciter_id']);
    final chapterId = _int(json['chapter_id']);
    if (reciterId == null || reciterId <= 0) return null;
    if (chapterId == null || chapterId < 1 || chapterId > 114) return null;
    final surahName = json['surah_name'];
    final reciterName = json['reciter_name'];
    return FullSurahResumeBookmark(
      reciterId: reciterId,
      chapterId: chapterId,
      surahName: surahName is String ? surahName : '',
      reciterName: reciterName is String ? reciterName : '',
      position: Duration(milliseconds: _int(json['position_ms']) ?? 0),
      duration: Duration(milliseconds: _int(json['duration_ms']) ?? 0),
      updatedAtMilliseconds: _int(json['updated_at_ms']) ?? 0,
    );
  }

  static int? _int(Object? value) => value is num ? value.toInt() : null;

  static int _nonNegative(int value) => value < 0 ? 0 : value;

  static int _clampPosition(int position, int duration) {
    final safe = _nonNegative(position);
    return duration > 0 && safe > duration ? duration : safe;
  }
}
