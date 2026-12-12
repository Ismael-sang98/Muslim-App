import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/time/clock.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_clock.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_key.dart';
import 'package:namaz_vakti/features/prayer_times/presentation/widgets/next_prayer_hero.dart';

import '../../../helpers/fake_clock.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('PERF-04: the countdown only ticks while its tab is visible', (
    tester,
  ) async {
    var reads = 0;
    DateTime countingClock() {
      reads++;
      return referenceNow;
    }

    final visible = ValueNotifier<bool>(false);
    addTearDown(visible.dispose);
    final next = NextPrayer(
      key: PrayerKey.values.first,
      time: '12:30',
      scheduledAt: referenceNow.add(const Duration(minutes: 30)),
    );

    await pumpApp(
      tester,
      ValueListenableBuilder<bool>(
        valueListenable: visible,
        builder: (_, enabled, child) =>
            TickerMode(enabled: enabled, child: child!),
        child: NextPrayerHero(next: next),
      ),
      overrides: [clockProvider.overrideWithValue(countingClock)],
    );

    final hiddenReads = reads;
    await tester.pump(const Duration(seconds: 5));
    expect(reads, hiddenReads, reason: 'no tick while the tab is hidden');

    visible.value = true;
    await tester.pump();
    final shownReads = reads;
    await tester.pump(const Duration(seconds: 3));
    expect(reads, greaterThanOrEqualTo(shownReads + 3));

    visible.value = false;
    await tester.pump();
    final hiddenAgain = reads;
    await tester.pump(const Duration(seconds: 5));
    expect(reads, hiddenAgain);
  });
}
