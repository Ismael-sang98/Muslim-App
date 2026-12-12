import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_scaffold.dart';
import '../../../app_update/presentation/update_dialog.dart';
import '../../../settings/application/settings_notifier.dart';
import '../../application/prayer_home_sync.dart';
import '../../application/prayer_providers.dart';
import '../widgets/prayer_home_body.dart';

/// Home tab (docs/05 §3 `PrayerHome`, docs/01 M1): next prayer, today's six
/// times, Qibla entry and verse of the day, in the ADR 0004 order.
class PrayerHomeScreen extends ConsumerStatefulWidget {
  const PrayerHomeScreen({super.key});

  @override
  ConsumerState<PrayerHomeScreen> createState() => _PrayerHomeScreenState();
}

class _PrayerHomeScreenState extends ConsumerState<PrayerHomeScreen>
    with WidgetsBindingObserver {
  String get _districtId => ref.read(settingsProvider).districtId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(offerUpdate(context, ref));
      ref.read(prayerHomeSyncProvider).pushWidgets(_districtId);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(prayerHomeSyncProvider).onResumed(_districtId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final districtId = settings.districtId;
    // Widgets and the persistent notification follow the next prayer.
    ref.listen(
      nextPrayerProvider(districtId),
      (_, _) =>
          ref.read(prayerHomeSyncProvider).onNextPrayerChanged(districtId),
    );
    return AppScaffold(
      inShell: true,
      body: PrayerHomeBody(
        districtId: districtId,
        cityName: settings.districtName,
      ),
    );
  }
}
