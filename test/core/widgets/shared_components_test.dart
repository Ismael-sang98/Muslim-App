import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/api/app_exception.dart';
import 'package:namaz_vakti/core/theme/app_palette.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/theme/user_theme_scope.dart';
import 'package:namaz_vakti/core/widgets/app_scaffold.dart';
import 'package:namaz_vakti/core/widgets/empty_state.dart';
import 'package:namaz_vakti/core/widgets/error_state.dart';
import 'package:namaz_vakti/core/widgets/fallback_badge.dart';
import 'package:namaz_vakti/core/widgets/glass_card.dart';
import 'package:namaz_vakti/core/widgets/legacy_dark_theme.dart';
import 'package:namaz_vakti/core/widgets/loading_skeleton.dart';
import 'package:namaz_vakti/core/widgets/offline_badge.dart';
import 'package:namaz_vakti/core/widgets/primary_button.dart';
import 'package:namaz_vakti/core/widgets/secondary_button.dart';
import 'package:namaz_vakti/core/widgets/section_header.dart';
import 'package:namaz_vakti/core/widgets/status_banner.dart';

import '../../helpers/pump_app.dart';

void main() {
  // Built lazily: ThemeData needs the test binding.
  final themes = <String, ThemeData Function()>{
    'light': () => AppTheme.lightTheme,
    'dark': () => AppTheme.darkTheme,
  };

  for (final MapEntry(key: name, value: themeOf) in themes.entries) {
    group('$name theme', () {
      Future<void> pump(WidgetTester tester, Widget child) =>
          pumpApp(tester, child, theme: themeOf(), locale: const Locale('fr'));

      testWidgets('PrimaryButton: tap, disabled and loading states', (
        tester,
      ) async {
        var taps = 0;
        await pump(
          tester,
          Column(
            children: [
              PrimaryButton(label: 'Go', onPressed: () => taps++),
              const PrimaryButton(label: 'Off', onPressed: null),
              PrimaryButton(
                label: 'Busy',
                onPressed: () => taps++,
                loading: true,
              ),
            ],
          ),
        );

        await tester.tap(find.text('Go'));
        expect(taps, 1);

        final disabled = tester.widget<Opacity>(
          find.ancestor(of: find.text('Off'), matching: find.byType(Opacity)),
        );
        expect(disabled.opacity, appButtonDisabledOpacity);

        expect(find.text('Busy'), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(find.byType(CircularProgressIndicator));
        expect(taps, 1);
        expect(tester.getSize(find.text('Go')).height, lessThan(56));
        expect(tester.getSize(find.byType(ElevatedButton).first).height, 56);
      });

      testWidgets('SecondaryButton is outlined in textPrimary', (tester) async {
        await pump(tester, SecondaryButton(label: 'Retry', onPressed: () {}));
        final button = tester.widget<OutlinedButton>(
          find.byType(OutlinedButton),
        );
        final side = button.style!.side!.resolve({})!;
        expect(side.width, SecondaryButton.borderWidth);
        final palette = themeOf().extension<AppPalette>()!;
        expect(side.color, palette.textPrimary.withValues(alpha: 0.6));
      });

      testWidgets('ErrorState shows the catalog message and retries', (
        tester,
      ) async {
        var retried = false;
        await pump(
          tester,
          ErrorState(
            error: const ApiException(AppErrorCode.quranKeyMissing),
            onRetry: () => retried = true,
          ),
        );
        expect(
          find.text(
            'Le contenu du Coran en ligne est indisponible dans cette version.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Réessayer'));
        expect(retried, isTrue);
      });

      testWidgets('ErrorState never shows a raw exception', (tester) async {
        await pump(tester, ErrorState(error: StateError('secret path /data')));
        expect(find.textContaining('secret'), findsNothing);
        expect(find.text('Erreur de chargement'), findsOneWidget);
        expect(find.text('Réessayer'), findsNothing);
      });

      testWidgets('EmptyState renders title and message', (tester) async {
        await pump(
          tester,
          const EmptyState(
            icon: Icons.bookmark_border,
            title: 'Rien',
            message: 'Ajoutez un favori',
          ),
        );
        expect(find.text('Rien'), findsOneWidget);
        expect(find.text('Ajoutez un favori'), findsOneWidget);
      });

      testWidgets('StatusBanner is a button only when tappable', (
        tester,
      ) async {
        var taps = 0;
        await pump(
          tester,
          Column(
            children: [
              StatusBanner(
                message: 'Alarmes',
                variant: StatusBannerVariant.warning,
                onTap: () => taps++,
              ),
              const StatusBanner(
                message: 'Hors ligne',
                variant: StatusBannerVariant.offline,
              ),
            ],
          ),
        );
        await tester.tap(find.text('Alarmes'));
        expect(taps, 1);
        expect(
          tester.getSize(find.byType(StatusBanner).first).height,
          greaterThanOrEqualTo(48),
        );
      });

      testWidgets('badges and section header use localized copy', (
        tester,
      ) async {
        await pump(
          tester,
          const Column(
            children: [
              OfflineBadge(),
              FallbackBadge(),
              SectionHeader(
                label: 'Apparence',
                icon: Icons.palette,
                color: Colors.orange,
              ),
            ],
          ),
        );
        expect(find.text('Hors ligne'), findsOneWidget);
        expect(find.textContaining('affiché en anglais'), findsOneWidget);
        expect(find.text('APPARENCE'), findsOneWidget);
      });

      testWidgets('LoadingSkeleton is announced once as loading', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pump(tester, LoadingSkeleton.list(count: 3, height: 56));
        expect(find.semantics.byLabel('Chargement…'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('GlassCard and AppScaffold follow the theme palette', (
        tester,
      ) async {
        await pump(
          tester,
          const AppScaffold(body: GlassCard(child: SizedBox(height: 40))),
        );
        final palette = themeOf().extension<AppPalette>()!;
        final base = tester.widget<ColoredBox>(
          find
              .descendant(
                of: find.byType(AppScaffold),
                matching: find.byType(ColoredBox),
              )
              .first,
        );
        expect(base.color, palette.backgroundBase);
      });
    });
  }

  testWidgets('ADR 0003: LegacyScaffold renders dark even in light mode', (
    tester,
  ) async {
    late AppPalette seen;
    await pumpApp(
      tester,
      LegacyScaffold(
        body: Builder(
          builder: (context) {
            seen = AppPalette.of(context);
            return const SizedBox();
          },
        ),
      ),
      theme: AppTheme.lightTheme,
    );
    expect(seen.backgroundBase, AppPalette.dark.backgroundBase);
  });

  testWidgets('ADR 0003: AppScaffold restores the user theme over the dark '
      'default', (tester) async {
    late AppPalette seen;
    await pumpApp(
      tester,
      UserThemeScope(
        theme: AppTheme.lightTheme,
        child: LegacyDarkTheme(
          child: AppScaffold(
            body: Builder(
              builder: (context) {
                seen = AppPalette.of(context);
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
      theme: AppTheme.lightTheme,
    );
    expect(seen.backgroundBase, AppPalette.light.backgroundBase);
  });
}
