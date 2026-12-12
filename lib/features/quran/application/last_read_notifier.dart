import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/quran_user_data_repository.dart';
import '../domain/quran_user_data.dart';

/// Last verse read (PRD M9.5): saved on opening, on scroll (debounced by
/// the reader) and on closing.
class LastReadNotifier extends Notifier<LastRead?> {
  @override
  LastRead? build() =>
      ref.watch(quranUserDataRepositoryProvider).readLastRead();

  Future<void> open({
    required int surahId,
    required String surahName,
    required int verseNumber,
  }) => _save(
    LastRead(surahId: surahId, surahName: surahName, verseNumber: verseNumber),
  );

  Future<void> updateVerse(int verseNumber) async {
    final current = state;
    if (current == null || verseNumber < 1) return;
    if (current.verseNumber == verseNumber) return;
    await _save(current.withVerse(verseNumber));
  }

  Future<void> _save(LastRead lastRead) async {
    if (lastRead.surahId < 1 ||
        lastRead.surahId > 114 ||
        lastRead.verseNumber < 1) {
      return;
    }
    state = lastRead;
    await ref.read(quranUserDataRepositoryProvider).saveLastRead(lastRead);
  }
}

final lastReadProvider = NotifierProvider<LastReadNotifier, LastRead?>(
  LastReadNotifier.new,
);
