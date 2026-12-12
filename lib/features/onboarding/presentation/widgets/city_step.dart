import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/selection_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/onboarding_notifier.dart';
import '../../domain/city_catalog.dart';
import '../../domain/district_match.dart';
import '../../application/city_catalog.dart';
import 'city_field.dart';
import 'location_detect_button.dart';
import 'onboarding_page.dart';

/// Step 1: GPS detection, province then district, « Continuer » enabled only
/// with a district of the chosen province (docs/01 M4 rule 3, DEF-01).
class CityStep extends ConsumerWidget {
  const CityStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final entrance = AppMotion.of(context, AppMotion.entrance);
    return OnboardingPage(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space24),
        child: Column(
          children: [
            const Spacer(),
            Image.asset(
              'assets/Logo.png',
              height: AppArtwork.cityLogo,
              fit: BoxFit.contain,
              color: AppPalette.of(context).artworkTint,
              colorBlendMode: BlendMode.srcIn,
            ).animate().fadeIn(duration: entrance, curve: AppMotion.curve),
            const Spacer(),
            LocationDetectButton(
              onDetected: (match) => _applyDetection(context, ref, match),
            ),
            const SizedBox(height: AppSpacing.space20),
            CityField(
              label: l10n.province,
              icon: Icons.public_rounded,
              placeholder: l10n.selectProvince,
              value: state.province?.name,
              onTap: () => unawaited(_pickProvince(context, ref)),
            ),
            const SizedBox(height: AppSpacing.space20),
            CityField(
              label: l10n.district,
              icon: Icons.location_on_outlined,
              placeholder: l10n.selectDistrict,
              value: state.district?.name,
              onTap: state.province == null
                  ? null
                  : () => unawaited(_pickDistrict(context, ref)),
            ),
            const Spacer(),
            PrimaryButton(
              label: l10n.continueButton,
              onPressed: state.canComplete
                  ? () => unawaited(notifier.complete())
                  : null,
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  void _applyDetection(
    BuildContext context,
    WidgetRef ref,
    DistrictMatch match,
  ) {
    ref.read(onboardingProvider.notifier).applyDetection(match);
    if (match.district == null) unawaited(_pickDistrict(context, ref));
  }

  Future<void> _pickProvince(BuildContext context, WidgetRef ref) async {
    final provinces = await ref.read(provincesProvider.future);
    if (!context.mounted) return;
    final picked = await SelectionSheet.show<Province>(
      context,
      title: AppLocalizations.of(context).selectProvince,
      items: [for (final p in provinces) SelectionItem(p, p.name)],
      selected: ref.read(onboardingProvider).province,
    );
    if (picked == null) return;
    ref.read(onboardingProvider.notifier).selectProvince(picked);
  }

  Future<void> _pickDistrict(BuildContext context, WidgetRef ref) async {
    final state = ref.read(onboardingProvider);
    final province = state.province;
    if (province == null) return;
    final picked = await SelectionSheet.show<District>(
      context,
      title: AppLocalizations.of(context).selectDistrictIn(province.name),
      items: [for (final d in province.districts) SelectionItem(d, d.name)],
      selected: state.district,
    );
    if (picked == null) return;
    ref.read(onboardingProvider.notifier).selectDistrict(picked);
  }
}
