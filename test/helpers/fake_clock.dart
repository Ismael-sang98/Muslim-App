export 'package:namaz_vakti/core/time/clock.dart' show Clock;

/// Frozen time for tests (docs/08 §3): never call `DateTime.now()` in a test.
/// Reference instant used across the suite: 2026-12-11 11:58:30 (Istanbul).
final DateTime referenceNow = DateTime(2026, 12, 11, 11, 58, 30);

/// A [Clock] that always returns the same instant.
class FixedClock {
  FixedClock([DateTime? instant]) : instant = instant ?? referenceNow;

  DateTime instant;

  DateTime call() => instant;

  /// Moves the frozen time forward by [delta].
  void advance(Duration delta) => instant = instant.add(delta);
}
