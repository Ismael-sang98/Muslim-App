import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/quran_user_data_repository.dart';
import '../domain/reading_rules.dart';

/// Arabic text size of the reader, persisted (PRD M9.4).
class ArabicFontSizeNotifier extends Notifier<double> {
  @override
  double build() =>
      ref.watch(quranUserDataRepositoryProvider).readArabicFontSize();

  Future<void> increase() => _set(ArabicFontSize.increase(state));

  Future<void> decrease() => _set(ArabicFontSize.decrease(state));

  Future<void> _set(double size) async {
    if (size == state) return;
    state = size;
    await ref.read(quranUserDataRepositoryProvider).writeArabicFontSize(size);
  }
}

final arabicFontSizeProvider = NotifierProvider<ArabicFontSizeNotifier, double>(
  ArabicFontSizeNotifier.new,
);

/// Translation size that goes with the Arabic size (PRD §5.14).
final translationFontSizeProvider = Provider<double>(
  (ref) => translationFontSize(ref.watch(arabicFontSizeProvider)),
);
