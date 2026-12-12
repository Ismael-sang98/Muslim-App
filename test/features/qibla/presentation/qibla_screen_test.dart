import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/location/location_repository.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/widgets/status_banner.dart';
import 'package:namaz_vakti/features/qibla/data/compass_repository.dart';
import 'package:namaz_vakti/features/qibla/presentation/screens/qibla_screen.dart';
import 'package:namaz_vakti/features/qibla/presentation/widgets/qibla_compass.dart';
import 'package:namaz_vakti/features/qibla/presentation/widgets/qibla_ready_view.dart';

import '../../../helpers/fake_qibla.dart';
import '../../../helpers/pump_app.dart';

void main() {
  late FakeLocationRepository location;
  late FakeCompass compass;
  late List<String> haptics;

  setUp(() {
    location = FakeLocationRepository();
    compass = FakeCompass();
    haptics = [];
    addTearDown(compass.close);
  });

  Future<void> pumpQibla(WidgetTester tester, {ThemeData? theme}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpApp(
      tester,
      const QiblaScreen(),
      locale: const Locale('en'),
      theme: theme ?? AppTheme.darkTheme,
      overrides: [
        locationRepositoryProvider.overrideWithValue(location),
        compassRepositoryProvider.overrideWithValue(compass),
      ],
    );
    await tester.pumpAndSettle();
  }

  /// The halo pulses forever while aligned: advance time instead of settling.
  Future<void> heading(WidgetTester tester, double degrees) async {
    compass.controller.add(degrees);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('explanation before the permission dialog, then the compass', (
    tester,
  ) async {
    location.accessNow = LocationAccess.denied;
    await pumpQibla(tester);
    expect(find.textContaining('the app needs your location'), findsOneWidget);
    expect(location.requests, 0);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(location.requests, 1);
    expect(find.byType(QiblaCompass), findsOneWidget);
    expect(find.text('151.6°'), findsOneWidget);
    expect(find.text('Rotate your phone'), findsOneWidget);
  });

  testWidgets('entering the alignment window: badge, one vibration; '
      'leaving and re-entering vibrates again', (tester) async {
    await pumpQibla(tester, theme: AppTheme.lightTheme);
    await heading(tester, 140);
    expect(find.text('Rotate your phone'), findsOneWidget);
    expect(haptics, isEmpty);

    await heading(tester, 149);
    expect(find.text('You are facing the Qibla'), findsOneWidget);
    expect(haptics, ['HapticFeedbackType.mediumImpact']);

    await heading(tester, 150);
    expect(haptics, hasLength(1));

    await heading(tester, 120);
    await heading(tester, 151);
    expect(haptics, hasLength(2));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('with animations off the halo is still: the screen settles', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpQibla(tester);
    compass.controller.add(151);
    await tester.pumpAndSettle();
    expect(find.text('You are facing the Qibla'), findsOneWidget);
  });

  testWidgets('last known position ⇒ approximate notice', (tester) async {
    location
      ..fix = null
      ..lastFix = (latitude: 41.0082, longitude: 28.9784);
    await pumpQibla(tester);
    expect(find.byType(StatusBanner), findsOneWidget);
  });

  testWidgets('no compass: message, no action', (tester) async {
    compass.hasSensor = false;
    await pumpQibla(tester);
    expect(
      find.text('No magnetometer sensor found on this device.'),
      findsOneWidget,
    );
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(QiblaCompass), findsNothing);
  });

  testWidgets('denied forever ⇒ "Open Settings" opens the app settings', (
    tester,
  ) async {
    location.accessNow = LocationAccess.deniedForever;
    await pumpQibla(tester);
    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();
    expect(location.appSettingsOpened, 1);
  });

  testWidgets('service off is re-checked when the app resumes', (tester) async {
    location.serviceOn = false;
    await pumpQibla(tester);
    expect(
      find.text('Location services are off. Please turn them on.'),
      findsOneWidget,
    );
    location.serviceOn = true;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(QiblaCompass), findsOneWidget);
  });

  group('qiblaDialSize (PRD M6.4, PLAT-02)', () {
    test('portrait: 45 % of the height, capped at 320', () {
      expect(qiblaDialSize(const Size(412, 600)), closeTo(270, 1e-9));
      expect(qiblaDialSize(const Size(412, 800)), 320);
    });

    test('landscape and narrow screens keep the 180 floor', () {
      expect(qiblaDialSize(const Size(900, 300)), 180);
      expect(qiblaDialSize(const Size(200, 800)), 180);
    });

    test('never wider than the screen less its margins', () {
      expect(qiblaDialSize(const Size(260, 900)), 228);
    });
  });
}
