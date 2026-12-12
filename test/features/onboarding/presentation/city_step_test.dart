import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/widgets/primary_button.dart';
import 'package:namaz_vakti/features/onboarding/application/city_catalog.dart';
import 'package:namaz_vakti/features/onboarding/application/onboarding_notifier.dart';
import 'package:namaz_vakti/features/onboarding/presentation/widgets/city_step.dart';
import 'package:namaz_vakti/features/settings/data/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/fake_settings.dart';
import '../onboarding_fixtures.dart';

void main() {
  Future<ProviderContainer> pumpCityStep(WidgetTester tester) async {
    await pumpApp(
      tester,
      const CityStep(),
      locale: const Locale('en'),
      theme: AppTheme.darkTheme,
      overrides: [
        provincesProvider.overrideWith((_) async => provinces),
        settingsRepositoryProvider.overrideWithValue(
          InMemorySettingsRepository(),
        ),
      ],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(CityStep)),
    );
    container.read(onboardingProvider.notifier).start();
    await tester.pumpAndSettle();
    return container;
  }

  VoidCallback? continueAction(WidgetTester tester) =>
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed;

  Future<void> pick(WidgetTester tester, String field, String item) async {
    await tester.tap(find.bySemanticsLabel(field));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  testWidgets('Continue is disabled after a province change (DEF-01)', (
    tester,
  ) async {
    await pumpCityStep(tester);
    expect(continueAction(tester), isNull);

    await pick(tester, 'Province', 'İSTANBUL');
    expect(continueAction(tester), isNull);
    await pick(tester, 'District', 'ÜSKÜDAR');
    expect(find.text('ÜSKÜDAR'), findsOneWidget);
    expect(continueAction(tester), isNotNull);

    await pick(tester, 'Province', 'MUŞ');
    expect(find.text('ÜSKÜDAR'), findsNothing);
    expect(continueAction(tester), isNull);
  });

  testWidgets('the district field is disabled until a province is chosen', (
    tester,
  ) async {
    await pumpCityStep(tester);
    await tester.tap(find.bySemanticsLabel('District'));
    await tester.pumpAndSettle();
    expect(find.text('BULANIK'), findsNothing);
  });

  testWidgets('the sheet search ignores Turkish diacritics', (tester) async {
    await pumpCityStep(tester);
    await tester.tap(find.bySemanticsLabel('Province'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'istanbul');
    await tester.pumpAndSettle();
    expect(find.text('İSTANBUL'), findsOneWidget);
    expect(find.text('MUŞ'), findsNothing);
  });
}
