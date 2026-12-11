import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/prayer_home_sync.dart';
import '../../application/prayer_providers.dart';

/// Warning shown above the home header while exact alarms are denied, so
/// prayer notifications may fire late. Tapping it opens the system setting.
class ExactAlarmBanner extends ConsumerWidget {
  const ExactAlarmBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final granted = ref.watch(exactAlarmGrantedProvider).valueOrNull;
    if (granted != false) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.space8,
        AppSpacing.screenMargin,
        0,
      ),
      child: StatusBanner(
        message: AppLocalizations.of(context).exactAlarmsDisabled,
        variant: StatusBannerVariant.warning,
        onTap: () => ref.read(prayerHomeSyncProvider).requestExactAlarms(),
      ),
    );
  }
}
