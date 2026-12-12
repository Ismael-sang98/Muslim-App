import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_palette.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/widgets/app_top_bar.dart';

import '../../helpers/pump_app.dart';

void main() {
  for (final name in ['light', 'dark']) {
    ThemeData theme() =>
        name == 'light' ? AppTheme.lightTheme : AppTheme.darkTheme;

    group('$name theme', () {
      testWidgets('tab: headline title, subtitle, header semantics', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpApp(
          tester,
          const AppTopBar.tab(title: 'Réglages', subtitle: 'MUŞ'),
          locale: const Locale('fr'),
          theme: theme(),
        );
        final title = tester.widget<Text>(find.text('Réglages'));
        final context = tester.element(find.text('Réglages'));
        expect(title.style?.color, AppPalette.of(context).textPrimary);
        expect(find.text('MUŞ'), findsOneWidget);
        expect(find.byTooltip('Retour'), findsNothing);
        expect(
          tester.getSemantics(find.text('Réglages')),
          containsSemantics(isHeader: true),
        );
        handle.dispose();
      });

      testWidgets('page: localized back tooltip pops the route', (
        tester,
      ) async {
        await pumpApp(
          tester,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const Scaffold(body: AppTopBar.page(title: 'À propos')),
                ),
              ),
              child: const Text('open'),
            ),
          ),
          locale: const Locale('fr'),
          theme: theme(),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Retour'), findsOneWidget);
        await tester.tap(find.byTooltip('Retour'));
        await tester.pumpAndSettle();
        expect(find.text('À propos'), findsNothing);
      });
    });
  }
}
