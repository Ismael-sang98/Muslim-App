import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/app/app_tab.dart';
import 'package:namaz_vakti/app/widgets/app_bottom_nav.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';

import '../../helpers/pump_app.dart';

void main() {
  Future<List<AppTab>> pumpNav(
    WidgetTester tester, {
    AppTab active = AppTab.home,
    Locale locale = const Locale('en'),
  }) async {
    final selected = <AppTab>[];
    await pumpApp(
      tester,
      Align(
        alignment: Alignment.bottomCenter,
        child: AppBottomNav(active: active, onSelect: selected.add),
      ),
      locale: locale,
      theme: AppTheme.darkTheme,
    );
    return selected;
  }

  testWidgets('exposes 4 localized labels to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpNav(tester, locale: const Locale('fr'));

    for (final label in ['Accueil', 'Coran', 'Découvrir', 'Réglages']) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    handle.dispose();
  });

  testWidgets('marks only the active tab as selected', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpNav(tester, active: AppTab.quran);

    expect(
      tester.getSemantics(find.bySemanticsLabel('Quran')),
      matchesSemantics(
        label: 'Quran',
        isSelected: true,
        hasSelectedState: true,
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Home')),
      matchesSemantics(
        label: 'Home',
        hasSelectedState: true,
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('tapping a tab selects it; the active tab is a no-op', (
    tester,
  ) async {
    final selected = await pumpNav(tester);

    await tester.tap(find.byIcon(AppTab.settings.icon));
    await tester.tap(find.byIcon(AppTab.home.icon));
    expect(selected, [AppTab.settings]);
  });

  testWidgets('long press shows the localized tooltip', (tester) async {
    await pumpNav(tester, locale: const Locale('tr'));

    await tester.longPress(find.byIcon(AppTab.explore.icon));
    await tester.pumpAndSettle();
    expect(find.text('Keşfet'), findsOneWidget);
  });
}
