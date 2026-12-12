import '../domain/audio_catalog.dart';
import '../domain/download_queue.dart';
import '../domain/download_rules.dart';

/// Translates the `namaz_vakti/quran_downloads` maps (TRD §4).

/// One `start` entry; tracks without a URL are never sent.
Map<String, Object?> downloadEntry(int reciterId, FullSurahTrack track) => {
  'reciter_id': reciterId,
  'chapter_id': track.chapterId,
  'name': track.name,
  'arabic_name': track.arabicName,
  'url': track.url,
  'file_size': track.fileSize,
  'format': track.format,
};

/// The `getState` answer; [wifiOnly] is the saved preference, used while the
/// native side has no queue.
DownloadQueueState downloadQueueFromNative(
  Map<String, Object?> raw, {
  required bool wifiOnly,
}) {
  final status = DownloadQueueStatus.parse(raw['status'] as String?);
  final rawQueue = raw['queue'];
  final pending = <QueuedSurah>[
    if (rawQueue is List)
      for (final item in rawQueue.whereType<Map<Object?, Object?>>())
        ?_queuedSurah(item),
  ];
  // Only « complete » may have nothing left; any other status without a
  // queue is a stale native write (it would keep the poll alive, DEF-15).
  if (status == DownloadQueueStatus.idle ||
      (pending.isEmpty && status != DownloadQueueStatus.complete)) {
    return DownloadQueueState(wifiOnly: wifiOnly);
  }
  return DownloadQueueState(
    status: status,
    pending: pending,
    total: _int(raw['total']),
    completed: _int(raw['completed']),
    progress: ((raw['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
    currentChapter: _int(raw['current_chapter']),
    wifiOnly: raw['wifi_only'] as bool? ?? wifiOnly,
  );
}

/// The `start` answer. The native side reports the files alone; the
/// required space adds the PRD §5.13 margin.
({DownloadStartOutcome outcome, int requiredBytes, int availableBytes})
downloadStartFromNative(Map<String, Object?> raw) {
  final outcome = DownloadStartOutcome.fromNative(raw['status'] as String?);
  if (outcome != DownloadStartOutcome.insufficientStorage) {
    return (outcome: outcome, requiredBytes: 0, availableBytes: 0);
  }
  return (
    outcome: outcome,
    requiredBytes: requiredStorage([_int(raw['required_bytes'])]),
    availableBytes: _int(raw['available_bytes']),
  );
}

QueuedSurah? _queuedSurah(Map<Object?, Object?> item) {
  final reciterId = (item['reciter_id'] as num?)?.toInt();
  final chapterId = (item['chapter_id'] as num?)?.toInt();
  if (reciterId == null || chapterId == null) return null;
  return QueuedSurah(
    reciterId: reciterId,
    chapterId: chapterId,
    name: item['name'] as String? ?? '',
  );
}

int _int(Object? value) => (value as num?)?.toInt() ?? 0;
