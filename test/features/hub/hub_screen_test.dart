import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/time/clock.dart';
import 'package:namaz_vakti/core/widgets/loading_skeleton.dart';
import 'package:namaz_vakti/features/calendar/application/calendar_providers.dart';
import 'package:namaz_vakti/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:namaz_vakti/features/hadith/application/hadith_edition_notifier.dart';
import 'package:namaz_vakti/features/hadith/domain/hadith.dart';
import 'package:namaz_vakti/features/hub/presentation/hub_screen.dart';
import 'package:namaz_vakti/features/hub/presentation/widgets/hub_tile.dart';

import '../../helpers/fake_clock.dart';
import '../../helpers/pump_app.dart';

void main() {
  Future<void> pumpHub(
    WidgetTester tester,
    Future<DailyHadith?> Function() daily, {
    ThemeData? theme,
  }) async {
    await pumpApp(
      tester,
      const HubScreen(),
      locale: const Locale('en'),
      theme: theme ?? AppTheme.darkTheme,
      overrides: <Override>[
        clockProvider.overrideWithValue(FixedClock().call),
        dailyHadithProvider.overrideWith((_) => daily()),
        calendarDataProvider.overrideWithValue(const []),
      ],
    );
    await tester.pumpAndSettle();
  }

  Future<void> unmount(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  const daily = (
    hadith: Hadith(
      number: 346,
      text: 'Actions are by intentions',
      grade: 'Sahih',
    ),
    collectionName: 'Sahih al Bukhari',
  );

  testWidgets('date subtitle, two tiles side by side, hadith of the day', (
    tester,
  ) async {
    await pumpHub(tester, () async => daily);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Friday 11 December 2026'), findsOneWidget);

    final tiles = find.byType(HubTile);
    expect(tiles, findsNWidgets(2));
    final calendar = tester.getRect(tiles.at(0));
    final hadith = tester.getRect(tiles.at(1));
    expect(calendar.top, hadith.top);
    expect(calendar.height, hadith.height);
    expect(calendar.right, lessThan(hadith.left));

    expect(find.text('Actions are by intentions'), findsOneWidget);
    expect(find.text('Sahih al Bukhari · Hadith 346'), findsOneWidget);
    expect(find.text('Sahih'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('hadith of the day: skeleton while loading, hidden on error', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const HubScreen(),
      locale: const Locale('en'),
      overrides: <Override>[
        clockProvider.overrideWithValue(FixedClock().call),
        dailyHadithProvider.overrideWith(
          (_) => Future<DailyHadith?>.delayed(const Duration(seconds: 1)),
        ),
      ],
    );
    await tester.pump();
    expect(find.byType(LoadingSkeleton), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await unmount(tester);

    await pumpHub(tester, () async => throw Exception('offline'));
    expect(find.byType(LoadingSkeleton), findsNothing);
    expect(find.text('HADITH OF THE DAY'), findsNothing);
    await unmount(tester);
  });

  testWidgets('the Calendar tile opens the calendar', (tester) async {
    await pumpHub(tester, () async => null, theme: AppTheme.lightTheme);
    await tester.tap(find.text('Calendar'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarScreen), findsOneWidget);
    await unmount(tester);
  });
}
