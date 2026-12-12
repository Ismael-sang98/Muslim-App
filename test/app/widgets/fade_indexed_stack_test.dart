import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/app/widgets/fade_indexed_stack.dart';

/// Shell-like harness: two scrollable tabs switched by [index].
class _Harness extends StatefulWidget {
  const _Harness();

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  int index = 0;

  Widget _list(String prefix) => ListView.builder(
    key: PageStorageKey(prefix),
    itemCount: 200,
    itemExtent: 50,
    itemBuilder: (_, i) => Text('$prefix $i'),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: FadeIndexedStack(index: index, children: [_list('A'), _list('B')]),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => index = 1 - index),
      ),
    ),
  );
}

ScrollPosition _position(WidgetTester tester, String firstItem) => tester
    .state<ScrollableState>(
      find.ancestor(
        of: find.text(firstItem, skipOffstage: false),
        matching: find.byType(Scrollable),
      ),
    )
    .position;

void main() {
  testWidgets('DEF-10: a tab keeps its scroll position after a round trip', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());

    await tester.drag(find.text('A 0'), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final scrolled = _position(tester, 'A 45').pixels;
    expect(scrolled, greaterThan(1000));

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(_position(tester, 'A 45').pixels, scrolled);
  });

  testWidgets('hidden tabs ignore taps and are hidden from screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const _Harness());

    expect(find.semantics.byLabel('A 0'), findsOneWidget);
    expect(find.semantics.byLabel('B 0'), findsNothing);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel('A 0'), findsNothing);
    expect(find.semantics.byLabel('B 0'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('switches instantly when animations are disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: _Harness(),
      ),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pump();

    final opacities = tester
        .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
        .map((o) => o.duration);
    expect(opacities, everyElement(Duration.zero));
  });
}
