import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/rolling_digits.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/prayer_clock.dart';

/// Name, time and per-second countdown of the next prayer. Only this part
/// rebuilds every second. When the next prayer changes, name and time
/// cross-fade with a light zoom; the countdown digits roll. Screen readers
/// get one label that changes once a minute (A11Y-03).
class NextPrayerHero extends ConsumerStatefulWidget {
  const NextPrayerHero({super.key, required this.next});

  final NextPrayer next;

  @override
  ConsumerState<NextPrayerHero> createState() => _NextPrayerHeroState();
}

class _NextPrayerHeroState extends ConsumerState<NextPrayerHero> {
  static const Duration _tick = Duration(seconds: 1);
  static const double _switchZoom = 0.92;

  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _tabVisible = true;
  bool _appVisible = true;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => _setAppVisible(true),
      onHide: () => _setAppVisible(false),
    );
    _update();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hidden shell tabs run with tickers disabled (FadeIndexedStack).
    _tabVisible = TickerMode.valuesOf(context).enabled;
    _syncTimer();
  }

  void _setAppVisible(bool visible) {
    _appVisible = visible;
    _syncTimer();
  }

  /// PERF-04: the per-second countdown only ticks while it can be seen.
  void _syncTimer() {
    final wanted = _tabVisible && _appVisible;
    if (wanted && _timer == null) {
      _update();
      _timer = Timer.periodic(_tick, (_) => _update());
    } else if (!wanted && _timer != null) {
      _timer!.cancel();
      _timer = null;
    }
  }

  @override
  void didUpdateWidget(NextPrayerHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.next != widget.next) _update();
  }

  void _update() {
    if (!mounted) return;
    final remaining = countdown(widget.next, ref.read(clockProvider)());
    if (remaining.isNegative) {
      // The marker passed: recompute the next prayer.
      ref.read(currentTimeProvider.notifier).refresh();
      return;
    }
    setState(() => _remaining = remaining);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final name = prayerName(l10n, widget.next.key.id);

    return Semantics(
      container: true,
      label: l10n.countdownSemantics(
        name,
        _remaining.inHours,
        _remaining.inMinutes % 60,
      ),
      child: ExcludeSemantics(
        child: Column(
          children: [
            Text(
              l10n.nextPrayer.toUpperCase(),
              style: AppTypography.overline.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.space8),
            AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.entrance),
              switchInCurve: AppMotion.curve,
              switchOutCurve: AppMotion.exitCurve,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: animation.drive(Tween(begin: _switchZoom, end: 1)),
                  child: child,
                ),
              ),
              child: _NameAndTime(
                key: ValueKey(widget.next.scheduledAt),
                name: name,
                time: widget.next.time,
              ),
            ),
            RollingDigits(
              formatCountdown(_remaining),
              style: AppTypography.countdown.copyWith(
                color: palette.accentNext,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NameAndTime extends StatelessWidget {
  const _NameAndTime({super.key, required this.name, required this.time});

  final String name;
  final String time;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      children: [
        Text(
          name,
          style: AppTypography.titleLarge.copyWith(color: palette.accentNext),
        ),
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppTypography.displayHeroMaxScale,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time.replaceAll(':', ' : '),
              style: AppTypography.displayHero.copyWith(
                color: palette.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
