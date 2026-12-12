import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/features/onboarding/application/onboarding_notifier.dart';
import 'package:namaz_vakti/features/onboarding/application/onboarding_permissions.dart';
import 'package:namaz_vakti/features/onboarding/domain/district_match.dart';
import 'package:namaz_vakti/features/settings/settings_provider.dart';

import '../fake_settings.dart';
import '../onboarding_fixtures.dart';

void main() {
  late ProviderContainer container;
  late FakeSettingsNotifier settings;

  OnboardingNotifier notifier() => container.read(onboardingProvider.notifier);
  OnboardingState state() => container.read(onboardingProvider);

  setUp(() {
    settings = FakeSettingsNotifier();
    container = ProviderContainer(
      overrides: [settingsProvider.overrideWith((_) => settings)],
    );
    notifier().start();
  });
  tearDown(() => container.dispose());

  test('starts on the splash, then the city step', () {
    final fresh = ProviderContainer();
    addTearDown(fresh.dispose);
    expect(fresh.read(onboardingProvider).step, OnboardingStep.splash);
    expect(state().step, OnboardingStep.city);
  });

  test('DEF-01: changing province clears district', () {
    notifier()
      ..selectProvince(istanbul)
      ..selectDistrict(uskudar);
    expect(state().canComplete, isTrue);

    notifier().selectProvince(mus);
    expect(state().province, mus);
    expect(state().district, isNull);
    expect(state().canComplete, isFalse);
  });

  test('re-selecting the same province keeps the district', () {
    notifier()
      ..selectProvince(istanbul)
      ..selectDistrict(uskudar)
      ..selectProvince(istanbul);
    expect(state().district, uskudar);
  });

  test('a district of another province is refused', () {
    notifier()
      ..selectProvince(mus)
      ..selectDistrict(uskudar);
    expect(state().district, isNull);
  });

  test('copyWith keeps omitted fields and clears explicit nulls', () {
    const base = OnboardingState(province: istanbul, district: uskudar);
    expect(base.copyWith().district, uskudar);
    expect(base.copyWith(district: null).district, isNull);
    expect(base.copyWith(district: null).province, istanbul);
  });

  test('GPS detection fills the province and the district', () {
    notifier().applyDetection(const DistrictMatch(istanbul, uskudar));
    expect(state().canComplete, isTrue);
    notifier().applyDetection(const DistrictMatch(mus, null));
    expect(state().province, mus);
    expect(state().district, isNull);
  });

  test('complete: arms the permissions, then saves the district', () async {
    notifier()
      ..selectProvince(istanbul)
      ..selectDistrict(uskudar);
    await notifier().complete();
    expect(state().step, OnboardingStep.completing);
    expect(container.read(pendingOnboardingPermissionsProvider), isTrue);
    expect(settings.savedCities, [('9541', 'ÜSKÜDAR', 'İSTANBUL')]);
    expect(container.read(onboardingCompleteProvider), isTrue);
  });

  test('complete without a district does nothing', () async {
    notifier().selectProvince(istanbul);
    await notifier().complete();
    expect(state().step, OnboardingStep.city);
    expect(settings.savedCities, isEmpty);
    expect(container.read(pendingOnboardingPermissionsProvider), isFalse);
  });

  test('no change is accepted once completing', () async {
    notifier()
      ..selectProvince(istanbul)
      ..selectDistrict(uskudar);
    await notifier().complete();
    notifier().selectProvince(mus);
    expect(state().province, istanbul);
  });
}
