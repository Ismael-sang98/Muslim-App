import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/selection_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/application/city_catalog.dart';
import '../../onboarding/domain/city_catalog.dart';
import '../../onboarding/domain/district_match.dart';
import '../../onboarding/presentation/widgets/location_detect_button.dart';
import '../../prayer_times/application/notification_sync.dart';
import '../../prayer_times/application/prayer_providers.dart';
import '../settings_provider.dart';

/// Settings › Location: GPS detection, province then district. Changing the
/// district replans the notifications (TX-05).
class LocationSection extends ConsumerStatefulWidget {
  const LocationSection({super.key});

  @override
  ConsumerState<LocationSection> createState() => _LocationSectionState();
}

class _LocationSectionState extends ConsumerState<LocationSection> {
  Province? _pendingProvince;

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final savedProvince = settings.villeProvinceNom ?? '';
    final provinceName =
        _pendingProvince?.name ??
        (savedProvince.isNotEmpty ? savedProvince : settings.villeNom);
    final districtName = settings.villeNom;

    return Column(
      children: [
        LocationDetectButton(onDetected: _applyDetected),
        const SizedBox(height: 8),
        _LocationRow(
          icon: Icons.public_rounded,
          label: l10n.city,
          value: provinceName.isNotEmpty ? provinceName : l10n.notSelected,
          onTap: () => unawaited(_pickProvince()),
        ),
        Divider(
          height: 16,
          thickness: 1,
          color: isDark
              ? Colors.white.withValues(alpha: 0.07)
              : Colors.black.withValues(alpha: 0.06),
        ),
        _LocationRow(
          icon: Icons.location_on_rounded,
          label: l10n.district,
          value: districtName.isNotEmpty ? districtName : l10n.notSelected,
          onTap: () => unawaited(_pickDistrict()),
        ),
      ],
    );
  }

  Future<void> _pickProvince() async {
    final provinces = await ref.read(provincesProvider.future);
    if (!mounted) return;
    final picked = await SelectionSheet.show<Province>(
      context,
      title: AppLocalizations.of(context).selectProvince,
      items: [for (final p in provinces) SelectionItem(p, p.name)],
      selected: _pendingProvince,
    );
    if (picked == null || !mounted) return;
    setState(() => _pendingProvince = picked);
    await Future<void>.delayed(AppMotion.page);
    if (mounted) await _pickDistrict();
  }

  Future<void> _pickDistrict() async {
    final provinces = await ref.read(provincesProvider.future);
    final savedName = ref.read(settingsProvider).villeProvinceNom ?? '';
    final province =
        _pendingProvince ??
        provinces.where((p) => p.name == savedName).firstOrNull;
    if (province == null) return _pickProvince();
    if (!mounted) return;
    final picked = await SelectionSheet.show<District>(
      context,
      title: AppLocalizations.of(context).selectDistrictIn(province.name),
      items: [for (final d in province.districts) SelectionItem(d, d.name)],
    );
    if (picked == null) return;
    await _save(province, picked);
  }

  void _applyDetected(DistrictMatch match) {
    final district = match.district;
    if (district != null) {
      unawaited(_save(match.province, district));
      return;
    }
    // Province only → pre-select it and let the user pick the district.
    setState(() => _pendingProvince = match.province);
    unawaited(_pickDistrict());
  }

  Future<void> _save(Province province, District district) async {
    final oldDistrictId = ref.read(settingsProvider).villeId;
    await ref
        .read(settingsProvider.notifier)
        .updateCity(district.id, district.name, provinceNom: province.name);
    if (oldDistrictId.isNotEmpty && oldDistrictId != district.id) {
      ref.invalidate(prayerDataProvider(oldDistrictId));
    }
    // TX-05: replans from the new district's cache; an empty cache cancels
    // every alarm and clears the persistent notification.
    await ref.read(notificationSchedulerProvider).request();
    if (mounted) setState(() => _pendingProvince = null);
  }
}

class _LocationRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _LocationRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(
                alpha: isDark ? 0.20 : 0.12,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.primaryGreen, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.4)
                        : AppTheme.darkGreen.withValues(alpha: 0.5),
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: isDark
                ? Colors.white.withValues(alpha: 0.28)
                : AppTheme.darkGreen.withValues(alpha: 0.3),
            size: 22,
          ),
        ],
      ),
    );
  }
}
