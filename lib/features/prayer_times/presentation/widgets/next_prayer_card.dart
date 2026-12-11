import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/daily_prayer_times.dart';
import '../../domain/prayer_clock.dart';
import '../../domain/prayer_key.dart';
import 'today_prayers_list.dart';

/// Whether the home card shows the six prayers. Collapsed at each launch,
/// kept while the process lives, never persisted (ADR 0005).
final todayPrayersExpandedProvider =
    NotifierProvider<TodayPrayersExpanded, bool>(TodayPrayersExpanded.new);

class TodayPrayersExpanded extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Hero of the home screen: next prayer, its time and countdown, with the
/// day's six prayers folded inside (docs/05 §2 `NextPrayerCard`, ADR 0005).
/// The whole card is the tap target.
class NextPrayerCard extends ConsumerWidget {
  const NextPrayerCard({
    super.key,
    required this.next,
    required this.today,
    required this.now,
    required this.current,
  });

  final NextPrayer next;
  final DailyPrayerTimes? today;
  final DateTime now;
  final PrayerKey? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final expanded = ref.watch(todayPrayersExpandedProvider);
    final day = today;
    return Semantics(
      button: true,
      expanded: expanded,
      label: expanded ? l10n.hideAllPrayers : l10n.showAllPrayers,
      child: GlassCard(
        blur: GlassCard.blurSubtle,
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            onTap: ref.read(todayPrayersExpandedProvider.notifier).toggle,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Countdown(next: next),
                  _Handle(expanded: expanded),
                  AnimatedSize(
                    duration: AppMotion.of(context, AppMotion.standard),
                    curve: AppMotion.emphasizedCurve,
                    alignment: Alignment.topCenter,
                    child: expanded && day != null
                        ? Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.space12,
                            ),
                            child: TodayPrayersList(
                              today: day,
                              now: now,
                              current: current,
                              next: next.key,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "All prayer times ⌄": tells the card can be opened; the chevron turns
/// over when it is.
class _Handle extends StatelessWidget {
  const _Handle({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.space12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              expanded ? l10n.hideAllPrayers : l10n.showAllPrayers,
              style: AppTypography.label.copyWith(color: palette.textSecondary),
            ),
            const SizedBox(width: AppSpacing.space4),
            AnimatedRotation(
              turns: expanded ? 0.5 : 0,
              duration: AppMotion.of(context, AppMotion.standard),
              curve: AppMotion.emphasizedCurve,
              child: Icon(
                Icons.expand_more_rounded,
                size: AppIconSize.md,
                color: palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Name, time and per-second countdown. Only this part rebuilds every
/// second; screen readers get one label that changes once a minute
/// (A11Y-03).
class _Countdown extends ConsumerStatefulWidget {
  const _Countdown({required this.next});

  final NextPrayer next;

  @override
  ConsumerState<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends ConsumerState<_Countdown> {
  static const Duration _tick = Duration(seconds: 1);

  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _update();
    _timer = Timer.periodic(_tick, (_) => _update());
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
            Text(
              name,
              style: AppTypography.titleLarge.copyWith(
                color: palette.accentNext,
              ),
            ),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: AppTypography.displayHeroMaxScale,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  widget.next.time.replaceAll(':', ' : '),
                  style: AppTypography.displayHero.copyWith(
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
            Text(
              formatCountdown(_remaining),
              style: AppTypography.countdown.copyWith(
                color: palette.accentNext,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
