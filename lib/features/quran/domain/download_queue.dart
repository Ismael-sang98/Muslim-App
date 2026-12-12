/// The native download queue as Dart sees it (docs/03 §2.6, GLOSSARY).
enum DownloadQueueStatus {
  idle,
  queued,
  waitingWifi,
  running,
  paused,
  error,
  complete;

  /// Native `status` value; anything unknown reads as [idle].
  static DownloadQueueStatus parse(String? raw) => switch (raw) {
    'queued' => queued,
    'waiting_wifi' => waitingWifi,
    'running' => running,
    'paused' => paused,
    'error' => error,
    'complete' => complete,
    _ => idle,
  };

  /// The queue is moving or about to: polling stays on (DEF-15).
  bool get isActive => this == queued || this == running || this == waitingWifi;

  /// Stopped by the user or by a failed file; « resume » restarts it.
  bool get isHalted => this == paused || this == error;
}

/// What became of a batch request (PRD M11.4, ERROR_CATALOG).
enum DownloadStartOutcome {
  /// Queued, downloading.
  started,

  /// Queued, waiting for an unmetered network (`DOWNLOAD_NO_WIFI`).
  noWifi,

  /// `DOWNLOAD_INSUFFICIENT_STORAGE` (PRD §5.13).
  insufficientStorage,

  /// Nothing downloadable was selected.
  empty,

  /// A queue is already in progress (`DOWNLOAD_CONFLICT`, DEF-14).
  conflict;

  /// Maps the native `start` answer.
  static DownloadStartOutcome fromNative(String? raw) => switch (raw) {
    'queued' || 'running' => started,
    'waiting_wifi' => noWifi,
    'insufficient_storage' => insufficientStorage,
    _ => empty,
  };
}

/// Result of deleting local files.
enum DownloadDeleteOutcome {
  deleted,

  /// The native queue still holds the surah (`DOWNLOAD_CONFLICT`, DEF-14).
  conflict,
}

/// One surah waiting in, or going through, the native queue.
class QueuedSurah {
  const QueuedSurah({
    required this.reciterId,
    required this.chapterId,
    required this.name,
  });

  final int reciterId;
  final int chapterId;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is QueuedSurah &&
      other.reciterId == reciterId &&
      other.chapterId == chapterId &&
      other.name == name;

  @override
  int get hashCode => Object.hash(reciterId, chapterId, name);
}

/// How one surah row relates to the queue.
enum QueuedRowStatus { none, waiting, downloading }

/// Snapshot of the native queue; immutable with value equality so a poll
/// that changes nothing rebuilds nothing.
class DownloadQueueState {
  const DownloadQueueState({
    this.status = DownloadQueueStatus.idle,
    this.pending = const [],
    this.total = 0,
    this.completed = 0,
    this.progress = 0,
    this.currentChapter = 0,
    this.wifiOnly = true,
    this.requiredBytes = 0,
    this.availableBytes = 0,
  });

  final DownloadQueueStatus status;

  /// Surahs not downloaded yet, current one included.
  final List<QueuedSurah> pending;
  final int total;
  final int completed;

  /// Progress of the current file, 0..1.
  final double progress;
  final int currentChapter;
  final bool wifiOnly;

  /// Last `insufficientStorage` figures (PRD §5.13).
  final int requiredBytes;
  final int availableBytes;

  bool get hasQueue => pending.isNotEmpty;
  bool get isComplete => status == DownloadQueueStatus.complete;

  /// The queue card shows while something is queued or just finished.
  bool get isVisible => hasQueue || isComplete;

  /// The surah being downloaded right now.
  QueuedSurah? get current {
    if (status != DownloadQueueStatus.running) return null;
    for (final item in pending) {
      if (item.chapterId == currentChapter) return item;
    }
    return null;
  }

  /// Whole-batch progress, 0..1. A paused file keeps its partial bytes
  /// (HTTP `Range` resume), so its progress still counts.
  double get fraction {
    if (isComplete) return 1;
    if (total <= 0) return 0;
    final partial = holdsChapter(currentChapter) ? progress : 0;
    return ((completed + partial) / total).clamp(0.0, 1.0);
  }

  bool holdsChapter(int chapterId) =>
      chapterId > 0 && pending.any((item) => item.chapterId == chapterId);

  /// Whether the queue holds `(reciterId, chapterId)` (DEF-14).
  bool holds(int reciterId, int chapterId) => pending.any(
    (item) => item.reciterId == reciterId && item.chapterId == chapterId,
  );

  QueuedRowStatus rowStatus(int reciterId, int chapterId) {
    final now = current;
    if (now != null &&
        now.reciterId == reciterId &&
        now.chapterId == chapterId) {
      return QueuedRowStatus.downloading;
    }
    return holds(reciterId, chapterId)
        ? QueuedRowStatus.waiting
        : QueuedRowStatus.none;
  }

  DownloadQueueState copyWith({
    bool? wifiOnly,
    int? requiredBytes,
    int? availableBytes,
  }) => DownloadQueueState(
    status: status,
    pending: pending,
    total: total,
    completed: completed,
    progress: progress,
    currentChapter: currentChapter,
    wifiOnly: wifiOnly ?? this.wifiOnly,
    requiredBytes: requiredBytes ?? this.requiredBytes,
    availableBytes: availableBytes ?? this.availableBytes,
  );

  @override
  bool operator ==(Object other) =>
      other is DownloadQueueState &&
      other.status == status &&
      _sameItems(other.pending, pending) &&
      other.total == total &&
      other.completed == completed &&
      other.progress == progress &&
      other.currentChapter == currentChapter &&
      other.wifiOnly == wifiOnly &&
      other.requiredBytes == requiredBytes &&
      other.availableBytes == availableBytes;

  @override
  int get hashCode => Object.hash(
    status,
    Object.hashAll(pending),
    total,
    completed,
    progress,
    currentChapter,
    wifiOnly,
    requiredBytes,
    availableBytes,
  );

  static bool _sameItems(List<QueuedSurah> a, List<QueuedSurah> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
