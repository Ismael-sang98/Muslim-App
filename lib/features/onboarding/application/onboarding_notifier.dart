import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

import '../../settings/application/settings_notifier.dart';
import '../domain/city_catalog.dart';
import '../domain/district_match.dart';
import 'onboarding_permissions.dart';

/// `OnboardingFlow` steps (docs/03 §2.2).
enum OnboardingStep { splash, city, completing }

/// Marks an omitted `copyWith` argument, so that `null` can be passed to
/// clear a field (DEF-01).
const Object _keep = Object();

@immutable
class OnboardingState {
  const OnboardingState({
    this.step = OnboardingStep.splash,
    this.province,
    this.district,
  });

  final OnboardingStep step;
  final Province? province;
  final District? district;

  /// « Continuer » is enabled only with a district of the chosen province.
  bool get canComplete {
    final chosen = district;
    return chosen != null && (province?.contains(chosen) ?? false);
  }

  OnboardingState copyWith({
    OnboardingStep? step,
    Object? province = _keep,
    Object? district = _keep,
  }) => OnboardingState(
    step: step ?? this.step,
    province: identical(province, _keep)
        ? this.province
        : province as Province?,
    district: identical(district, _keep)
        ? this.district
        : district as District?,
  );
}

class OnboardingNotifier extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  /// Splash → city selection.
  void start() {
    if (state.step == OnboardingStep.splash) {
      state = state.copyWith(step: OnboardingStep.city);
    }
  }

  /// DEF-01: another province clears the district.
  void selectProvince(Province province) {
    if (state.step != OnboardingStep.city || province == state.province) {
      return;
    }
    state = state.copyWith(province: province, district: null);
  }

  /// Ignored when [district] does not belong to the selected province.
  void selectDistrict(District district) {
    if (state.step != OnboardingStep.city) return;
    if (!(state.province?.contains(district) ?? false)) return;
    state = state.copyWith(district: district);
  }

  /// GPS result: the province, and its district when one was recognised.
  void applyDetection(DistrictMatch match) {
    if (state.step != OnboardingStep.city) return;
    state = state.copyWith(province: match.province, district: match.district);
  }

  /// City selection → completing: saves the district (which shows
  /// `MainShell`) after arming the deferred permission requests.
  Future<void> complete() async {
    final province = state.province;
    final district = state.district;
    if (state.step != OnboardingStep.city || !state.canComplete) return;
    state = state.copyWith(step: OnboardingStep.completing);
    ref.read(pendingOnboardingPermissionsProvider.notifier).arm();
    await ref
        .read(settingsProvider.notifier)
        .updateDistrict(
          districtId: district!.id,
          districtName: district.name,
          provinceName: province!.name,
        );
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
      OnboardingNotifier.new,
    );

/// `isOnboardingComplete`: a district is saved.
final onboardingCompleteProvider = Provider<bool>(
  (ref) => ref.watch(settingsProvider).hasDistrict,
);
