import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/selection_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../onboarding/application/city_catalog.dart';
import '../../../onboarding/domain/city_catalog.dart';
import '../../../onboarding/domain/district_match.dart';
import '../../../onboarding/presentation/widgets/location_detect_button.dart';
import '../../application/settings_notifier.dart';
import 'settings_group.dart';
import 'settings_link_tile.dart';

/// GPS detection, province then district. Saving a district runs TX-05.
class LocationSection extends ConsumerStatefulWidget {
  const LocationSection({super.key});

  @override
  ConsumerState<LocationSection> createState() => _LocationSectionState();
}

class _LocationSectionState extends ConsumerState<LocationSection> {
  /// Province chosen in the picker, before its district is.
  Province? _pending;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final l10n = AppLocalizations.of(context);
    final province = _pending?.name ?? settings.provinceName;
    return SettingsGroup(
      label: l10n.sectionLocation,
      icon: Icons.location_on_outlined,
      child: Column(
        children: [
          LocationDetectButton(onDetected: _applyDetected),
          const SizedBox(height: AppSpacing.space8),
          SettingsLinkTile(
            icon: Icons.public_rounded,
            label: l10n.province,
            value: province.isNotEmpty ? province : l10n.notSelected,
            onTap: () => unawaited(_pickProvince()),
          ),
          Divider(color: AppPalette.of(context).divider),
          SettingsLinkTile(
            icon: Icons.location_on_rounded,
            label: l10n.district,
            value: settings.districtName.isNotEmpty
                ? settings.districtName
                : l10n.notSelected,
            onTap: () => unawaited(_pickDistrict()),
          ),
        ],
      ),
    );
  }

  Future<void> _pickProvince() async {
    final provinces = await ref.read(provincesProvider.future);
    if (!mounted) return;
    final picked = await SelectionSheet.show<Province>(
      context,
      title: AppLocalizations.of(context).selectProvince,
      items: [for (final p in provinces) SelectionItem(p, p.name)],
      selected: _pending,
    );
    if (picked == null || !mounted) return;
    setState(() => _pending = picked);
    await Future<void>.delayed(AppMotion.of(context, AppMotion.page));
    if (mounted) await _pickDistrict();
  }

  Future<void> _pickDistrict() async {
    final provinces = await ref.read(provincesProvider.future);
    final saved = ref.read(settingsProvider).provinceName;
    final province =
        _pending ?? provinces.where((p) => p.name == saved).firstOrNull;
    if (province == null) return _pickProvince();
    if (!mounted) return;
    final picked = await SelectionSheet.show<District>(
      context,
      title: AppLocalizations.of(context).selectDistrictIn(province.name),
      items: [for (final d in province.districts) SelectionItem(d, d.name)],
    );
    if (picked != null) await _save(province, picked);
  }

  void _applyDetected(DistrictMatch match) {
    final district = match.district;
    if (district != null) {
      unawaited(_save(match.province, district));
      return;
    }
    setState(() => _pending = match.province);
    unawaited(_pickDistrict());
  }

  Future<void> _save(Province province, District district) async {
    await ref
        .read(settingsProvider.notifier)
        .updateDistrict(
          districtId: district.id,
          districtName: district.name,
          provinceName: province.name,
        );
    if (mounted) setState(() => _pending = null);
  }
}
