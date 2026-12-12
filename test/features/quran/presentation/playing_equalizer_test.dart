import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/quran/presentation/widgets/playing_equalizer.dart';

void main() {
  Widget host({required bool playing, bool disableAnimations = false}) =>
      MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: PlayingEqualizer(playing: playing, color: Colors.green),
          ),
        ),
      );

  List<double> heights(WidgetTester tester) => tester
      .widgetList<Container>(find.byType(Container))
      .map((bar) => bar.constraints?.maxHeight ?? 0)
      .toList();

  testWidgets('moves while playing', (tester) async {
    await tester.pumpWidget(host(playing: true));
    final before = heights(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(heights(tester), isNot(before));
  });

  testWidgets('still when paused', (tester) async {
    await tester.pumpWidget(host(playing: false));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('still when animations are off (A11Y-07)', (tester) async {
    await tester.pumpWidget(host(playing: true, disableAnimations: true));
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
