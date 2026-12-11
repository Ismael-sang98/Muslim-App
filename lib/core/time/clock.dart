import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Source of the current instant (docs/06_CODING_RULES.md §3): business code
/// never calls `DateTime.now()` directly, tests override [clockProvider].
typedef Clock = DateTime Function();

final clockProvider = Provider<Clock>((_) => DateTime.now);

/// Shared minute clock of the prayer-derived providers. It makes a day or
/// month rollover observable while the app stays open (docs/01 M1 rule 7).
class CurrentTimeNotifier extends Notifier<DateTime> {
  static const Duration tick = Duration(minutes: 1);

  @override
  DateTime build() {
    final clock = ref.watch(clockProvider);
    final timer = Timer.periodic(tick, (_) => state = clock());
    ref.onDispose(timer.cancel);
    return clock();
  }

  /// Re-reads the clock now (app resumed, countdown elapsed).
  void refresh() => state = ref.read(clockProvider)();
}

final currentTimeProvider = NotifierProvider<CurrentTimeNotifier, DateTime>(
  CurrentTimeNotifier.new,
);
