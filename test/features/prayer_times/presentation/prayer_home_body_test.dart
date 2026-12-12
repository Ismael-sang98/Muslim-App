import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_motion.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/time/clock.dart';
import 'package:namaz_vakti/core/widgets/error_state.dart';
import 'package:namaz_vakti/core/widgets/offline_badge.dart';
import 'package:namaz_vakti/core/widgets/prayer_row.dart';
import 'package:namaz_vakti/core/widgets/status_banner.dart';
import 'package:namaz_vakti/features/prayer_times/application/prayer_providers.dart';
import 'package:namaz_vakti/features/prayer_times/domain/data_freshness.dart';
import 'package:namaz_vakti/features/prayer_times/domain/monthly_prayer_schedule.dart';
import 'package:namaz_vakti/features/prayer_times/domain/prayer_data_state.dart';
import 'package:namaz_vakti/features/prayer_times/presentation/widgets/prayer_home_body.dart';
import 'package:namaz_vakti/features/quran/application/daily_verse_provider.dart';
import 'package:namaz_vakti/features/quran/application/quran_providers.dart';
import 'package:namaz_vakti/features/quran/domain/verse.dart';

import '../../../helpers/builders.dart';
import '../../../helpers/fake_clock.dart';
import '../../../helpers/pump_app.dart';

class _StaticPrayerData extends PrayerDataNotifier {
  _StaticPrayerData(this._state);

  final PrayerDataState _state;

  @override
  PrayerDataState build(String arg) => _state;
}

PrayerDataLoaded _loaded({bool failed = false, Duration age = Duration.zero}) =>
    PrayerDataLoaded(
      schedule: MonthlyPrayerSchedule(
        monthKey: '2026-12',
        days: monthDays('2026-12', fromDay: 11),
        cachedAt: referenceNow.subtract(age),
      ),
      freshness: freshnessOf(referenceNow.subtract(age), referenceNow),
      lastRequestFailed: failed,
    );

void main() {
  final themes = <String, ThemeData Function()>{
    'light': () => AppTheme.lightTheme,
    'dark': () => AppTheme.darkTheme,
  };

  Future<void> pumpBody(
    WidgetTester tester,
    PrayerDataState state, {
    required ThemeData theme,
    bool exactAlarms = true,
    DateTime? at,
  }) async {
    final clock = FixedClock(at);
    await pumpApp(
      tester,
      const PrayerHomeBody(districtId: '9541', cityName: 'İstanbul'),
      theme: theme,
      locale: const Locale('en'),
      overrides: [
        clockProvider.overrideWithValue(clock.call),
        prayerDataProvider.overrideWith(() => _StaticPrayerData(state)),
        exactAlarmGrantedProvider.overrideWith((_) async => exactAlarms),
        selectedQuranLanguageProvider.overrideWithValue('en'),
        dailyVerseProvider.overrideWith(
          (_) async => const Verse(
            verseKey: '1:1',
            verseNumber: 1,
            arabic: 'بِسْمِ ٱللَّهِ',
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  /// Disposes the scope so the minute clock and countdown timers stop.
  Future<void> unmount(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox.shrink());

  for (final MapEntry(key: name, value: themeOf) in themes.entries) {
    group('$name theme', () {
      testWidgets('ADR 0005 order: next prayer card, Qibla, verse; '
          'the prayer after the next shown, the rest folded', (tester) async {
        tester.view.physicalSize = const Size(1080, 4000);
        addTearDown(tester.view.reset);
        await pumpBody(tester, _loaded(), theme: themeOf());

        double top(Finder f) => tester.getTopLeft(f).dy;
        final next = top(find.text('NEXT PRAYER'));
        final handle = top(find.text('All prayer times'));
        final qibla = top(find.text('Qibla Direction'));
        final verse = top(find.text('Verse of the Day'));
        expect(next, lessThan(handle));
        expect(handle, lessThan(qibla));
        expect(qibla, lessThan(verse));
        // Folded: no repeat of the hero — the prayer after Dhuhr shows.
        final visible = find.byType(PrayerRow).hitTestable();
        expect(visible, findsOneWidget);
        final row = tester.widget<PrayerRow>(visible);
        expect(row.name, 'Asr');
        expect(row.status, PrayerRowStatus.upcoming);
        await unmount(tester);
      });

      testWidgets('tapping the card unfolds and folds the six prayers', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        tester.view.physicalSize = const Size(1080, 4000);
        addTearDown(tester.view.reset);
        await pumpBody(tester, _loaded(), theme: themeOf());
        expect(
          tester.getSemantics(find.bySemanticsLabel('All prayer times')),
          containsSemantics(
            label: 'All prayer times',
            isButton: true,
            hasExpandedState: true,
            isExpanded: false,
            hasTapAction: true,
          ),
        );

        await tester.tap(find.text('NEXT PRAYER'));
        await tester.pumpAndSettle();
        expect(find.byType(PrayerRow).hitTestable(), findsNWidgets(6));
        expect(find.text('Hide prayer times'), findsOneWidget);
        final rows = tester.widgetList<PrayerRow>(find.byType(PrayerRow));
        expect(
          rows.where((r) => r.status == PrayerRowStatus.next).single.name,
          'Dhuhr',
        );

        await tester.tap(find.text('Hide prayer times'));
        await tester.pumpAndSettle();
        expect(find.byType(PrayerRow).hitTestable(), findsOneWidget);
        semantics.dispose();
        await unmount(tester);
      });

      testWidgets('countdown has one screen-reader label (A11Y-03)', (
        tester,
      ) async {
        await pumpBody(tester, _loaded(), theme: themeOf());
        // 11:58:30 → ogle 13:04 ⇒ 1 h 5 min.
        expect(find.bySemanticsLabel('Dhuhr in 1 h 5 min'), findsOneWidget);
        await unmount(tester);
      });
    });
  }

  testWidgets('after Yatsı the folded line is tomorrow\'s Sunrise, and no '
      'İmsak marked next', (tester) async {
    await pumpBody(
      tester,
      _loaded(),
      theme: AppTheme.darkTheme,
      at: DateTime(2026, 12, 11, 22, 30),
    );
    final visible = find.byType(PrayerRow).hitTestable();
    expect(visible, findsOneWidget);
    final row = tester.widget<PrayerRow>(visible);
    expect(row.name, 'Sunrise · Tomorrow');
    expect(row.status, PrayerRowStatus.upcoming);
    final rows = tester.widgetList<PrayerRow>(find.byType(PrayerRow));
    expect(rows.where((r) => r.status == PrayerRowStatus.next), isEmpty);
    await unmount(tester);
  });

  testWidgets('district sits flush right on the Gregorian date line', (
    tester,
  ) async {
    await pumpBody(tester, _loaded(), theme: AppTheme.darkTheme);
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final city = find.textContaining('İstanbul');
    final date = find.textContaining('December 2026');
    expect(tester.getTopRight(city).dx, closeTo(width - 20, 1));
    expect(
      tester.getBottomLeft(city).dy,
      closeTo(tester.getBottomLeft(date).dy, 4),
    );
    await unmount(tester);
  });

  testWidgets('DEF-13: OfflineBadge only when not fresh and refresh failed', (
    tester,
  ) async {
    final theme = AppTheme.darkTheme;
    await pumpBody(tester, _loaded(failed: true), theme: theme);
    expect(find.byType(OfflineBadge), findsNothing, reason: 'still fresh');
    await unmount(tester);

    const aging = Duration(hours: 30);
    await pumpBody(tester, _loaded(age: aging), theme: theme);
    expect(find.byType(OfflineBadge), findsNothing, reason: 'no failure');
    await unmount(tester);

    await pumpBody(tester, _loaded(age: aging, failed: true), theme: theme);
    expect(find.byType(OfflineBadge), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('exact alarms denied ⇒ warning banner above the header', (
    tester,
  ) async {
    final theme = AppTheme.lightTheme;
    await pumpBody(tester, _loaded(), theme: theme);
    expect(find.byType(StatusBanner), findsNothing);
    await unmount(tester);

    await pumpBody(tester, _loaded(), theme: theme, exactAlarms: false);
    expect(find.byType(StatusBanner), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('no district ⇒ ErrorState without retry; no data ⇒ retry', (
    tester,
  ) async {
    final theme = AppTheme.lightTheme;
    await pumpBody(
      tester,
      const PrayerDataError(PrayerDataErrorReason.noCity),
      theme: theme,
    );
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    await unmount(tester);

    await pumpBody(
      tester,
      const PrayerDataError(PrayerDataErrorReason.noData),
      theme: theme,
    );
    expect(find.text('Retry'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('AppMotion.of drops durations when animations are off', (
    tester,
  ) async {
    late Duration on;
    late Duration off;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          on = AppMotion.of(context, AppMotion.entrance);
          return MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Builder(
              builder: (inner) {
                off = AppMotion.of(inner, AppMotion.entrance);
                return const SizedBox.shrink();
              },
            ),
          );
        },
      ),
    );
    expect(on, AppMotion.entrance);
    expect(off, Duration.zero);
  });
}
