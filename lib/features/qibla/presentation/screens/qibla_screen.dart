import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/qibla_notifier.dart';
import '../../domain/qibla_status.dart';
import '../widgets/qibla_error_view.dart';
import '../widgets/qibla_rationale_view.dart';
import '../widgets/qibla_ready_view.dart';

/// Qibla compass (docs/05 §3 `Qibla`, PRD M6). Re-checks the blocking states
/// when the app comes back to the foreground (PRD M6.2).
class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});

  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(ref.read(qiblaProvider.notifier).onResumed()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Column(
        children: [
          AppTopBar.page(title: AppLocalizations.of(context).qibla),
          const Expanded(child: _QiblaBody()),
        ],
      ),
    );
  }
}

class _QiblaBody extends ConsumerWidget {
  const _QiblaBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(qiblaProvider);
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.standard),
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.exitCurve,
      transitionBuilder: (child, animation) =>
          AppMotion.fadeScaleTransition(animation: animation, child: child),
      child: KeyedSubtree(
        key: ValueKey(status.runtimeType),
        child: switch (status) {
          QiblaLoading() => Center(
            child: CircularProgressIndicator(
              color: AppPalette.of(context).accentPositive,
            ),
          ),
          QiblaPermissionRationale() => const QiblaRationaleView(),
          QiblaReady(:final bearing, :final approximate) => QiblaReadyView(
            bearing: bearing,
            approximate: approximate,
          ),
          _ => QiblaErrorView(status: status),
        },
      ),
    );
  }
}
