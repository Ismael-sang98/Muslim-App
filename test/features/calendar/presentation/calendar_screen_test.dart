import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_palette.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/time/clock.dart';
import 'package:namaz_vakti/core/widgets/prayer_row.dart';
import 'package:namaz_vakti/features/calendar/application/calendar_providers.dart';
import 'package:namaz_vakti/features/calendar/presentation/screens/calendar_screen.dart';
import 'package:namaz_vakti/features/calendar/presentation/widgets/day_cell.dart';

import '../../../helpers/builders.dart';
import '../../../helpers/fake_clock.dart';
import '../../../helpers/pump_app.dart';

void main() {
  Future<void> pumpCalendar(WidgetTester tester, {ThemeData? theme}) async {
    final days = [
      for (final day in monthDays('2026-12', fromDay: 11))
        dayTimes(
          day.date,
          dateHijri: '${int.parse(day.date.substring(8)) - 9} Recep 1448',
        ),
    ];
    await pumpApp(
      tester,
      const CalendarScreen(),
      locale: const Locale('en'),
      theme: theme ?? AppTheme.darkTheme,
      overrides: [
        clockProvider.overrideWithValue(FixedClock().call),
        calendarDataProvider.overrideWithValue(days),
      ],
    );
    await tester.pumpAndSettle();
  }

  /// Stops the minute clock.
  Future<void> unmount(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  Finder cellFinder(int day) =>
      find.byWidgetPredicate((w) => w is DayCell && w.day == day);

  DayCell cell(WidgetTester tester, int day) =>
      tester.widget<DayCell>(cellFinder(day));

  testWidgets('Monday first, Friday in bold accentPositive', (tester) async {
    await pumpCalendar(tester);
    final headers = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(Row),
            matching: find.byWidgetPredicate(
              (w) => w is Text && (w.data?.length ?? 0) == 3,
            ),
          ),
        )
        .map((t) => t.data)
        .toList();
    expect(headers.take(7), ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']);
    final friday = tester.widget<Text>(find.text('Fri'));
    final palette = AppPalette.dark;
    expect(friday.style!.color, palette.accentPositive);
    expect(friday.style!.fontWeight, FontWeight.w700);
    await unmount(tester);
  });

  testWidgets('today is ringed; days without data are inert', (tester) async {
    await pumpCalendar(tester);
    expect(find.text('December 2026'), findsOneWidget);
    expect(cell(tester, 11).isToday, isTrue);
    expect(cell(tester, 12).isToday, isFalse);
    expect(cell(tester, 5).onTap, isNull);
    expect(cell(tester, 12).onTap, isNotNull);

    await tester.tap(cellFinder(5));
    await tester.pumpAndSettle();
    expect(find.byType(PrayerRow), findsNothing);
    await unmount(tester);
  });

  testWidgets('a loaded day opens its sheet: date, hijri, six times with '
      'Material icons', (tester) async {
    await pumpCalendar(tester);
    await tester.tap(cellFinder(12));
    await tester.pumpAndSettle();
    expect(find.text('Saturday 12 December 2026'), findsOneWidget);
    expect(find.text('3 Recep 1448'), findsOneWidget);
    expect(find.byType(PrayerRow), findsNWidgets(6));
    expect(find.byIcon(Icons.nights_stay_rounded), findsOneWidget);
    expect(find.text('19 : 10'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('ADR 0006: Hijri day under each day, month on its first day, '
      'span in the header', (tester) async {
    await pumpCalendar(tester);
    expect(find.text('Jumada al-Akhirah – Rajab 1448'), findsOneWidget);
    // Diyanet where loaded…
    expect(cell(tester, 12).hijri, '3');
    expect(cell(tester, 12).semanticsLabel, '12, 3 Rajab 1448');
    // …the aligned calculation before: 10 Dec is 1 Rajab, not a duplicate 2.
    expect(cell(tester, 10).hijri, '1 Raj');
    expect(cell(tester, 10).hijriMonthStart, isTrue);
    expect(cell(tester, 9).hijri, isNot('1 Raj'));
    expect(cell(tester, 9).hijriMonthStart, isFalse);
    await unmount(tester);
  });

  testWidgets('arrows step months; other months have no data', (tester) async {
    await pumpCalendar(tester, theme: AppTheme.lightTheme);
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    expect(find.text('January 2027'), findsOneWidget);
    expect(cell(tester, 1).onTap, isNull);
    expect(cell(tester, 11).isToday, isFalse);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('landscape: the grid scrolls instead of overflowing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 1080);
    addTearDown(tester.view.reset);
    await pumpCalendar(tester);
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });
}
