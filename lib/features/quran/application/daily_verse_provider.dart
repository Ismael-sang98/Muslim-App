import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/quran_repository.dart';
import '../domain/verse.dart';
import 'quran_providers.dart';

/// Verse of the day (PRD §5.11), shown on the home screen.
final dailyVerseProvider = FutureProvider<Verse?>((ref) {
  ref.watch(quranConnectivityProvider);
  return ref.watch(quranRepositoryProvider).dailyVerse();
});
