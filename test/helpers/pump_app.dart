import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/l10n/app_localizations.dart';

/// Pumps [child] inside a localized [MaterialApp] and a [ProviderScope].
///
/// Uses plain Material themes unless [theme] is given (e.g.
/// `AppTheme.darkTheme` to test components against the design tokens).
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  Locale locale = const Locale('tr'),
  ThemeMode themeMode = ThemeMode.dark,
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: theme ?? ThemeData.light(),
        darkTheme: theme ?? ThemeData.dark(),
        themeMode: themeMode,
        home: Scaffold(body: child),
      ),
    ),
  );
}
