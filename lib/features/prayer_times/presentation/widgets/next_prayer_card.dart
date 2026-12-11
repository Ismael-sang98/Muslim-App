import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/daily_prayer_times.dart';
import '../../domain/prayer_clock.dart';
import '../../domain/prayer_key.dart';
import 'next_prayer_hero.dart';
import 'today_prayers_list.dart';

/// Whether the home card shows the six prayers. Folded at each launch,
/// kept while the process lives, never persisted (ADR 0005).
final todayPrayersExpandedProvider =
    NotifierProvider<TodayPrayersExpanded, bool>(TodayPrayersExpanded.new);

class TodayPrayersExpanded extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// Hero of the home screen: next prayer, its time and countdown, then the
/// day's prayers with the next one pinned and the others folded (docs/05 §2
/// `NextPrayerCard`, ADR 0005). The whole card is the tap target; one
/// controller drives the cascade and the chevron so they never drift apart.
class NextPrayerCard extends ConsumerStatefulWidget {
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
  ConsumerState<NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends ConsumerState<NextPrayerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    value: ref.read(todayPrayersExpandedProvider) ? 1 : 0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reveal.duration = AppMotion.of(context, AppMotion.entrance);
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  /// The next marker belongs to today's list only before Yatsı; afterwards
  /// it is tomorrow's İmsak and the current prayer is pinned instead.
  PrayerKey? get _nextToday {
    final day = widget.today?.day;
    final at = widget.next.scheduledAt;
    final sameDay =
        day != null &&
        day.year == at.year &&
        day.month == at.month &&
        day.day == at.day;
    return sameDay ? widget.next.key : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expanded = ref.watch(todayPrayersExpandedProvider);
    ref.listen(todayPrayersExpandedProvider, (_, open) {
      unawaited(open ? _reveal.forward() : _reveal.reverse());
    });
    final day = widget.today;
    final nextToday = _nextToday;
    return PressableScale(
      child: Semantics(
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
                    NextPrayerHero(next: widget.next),
                    const SizedBox(height: AppSpacing.space12),
                    if (day != null)
                      TodayPrayersList(
                        today: day,
                        now: widget.now,
                        current: widget.current,
                        next: nextToday,
                        pinned: nextToday ?? widget.current,
                        reveal: _reveal,
                      ),
                    _Handle(expanded: expanded, turn: _reveal),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "All prayer times ⌄": says the card opens; the chevron follows the
/// unfolding and the label cross-fades.
class _Handle extends StatelessWidget {
  const _Handle({required this.expanded, required this.turn});

  final bool expanded;
  final Animation<double> turn;

  static final Animatable<double> _halfTurn = Tween<double>(
    begin: 0,
    end: 0.5,
  ).chain(CurveTween(curve: AppMotion.emphasizedCurve));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final label = expanded ? l10n.hideAllPrayers : l10n.showAllPrayers;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.space12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: AppMotion.of(context, AppMotion.fast),
              child: Text(
                label,
                key: ValueKey(label),
                style: AppTypography.label.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space4),
            RotationTransition(
              turns: turn.drive(_halfTurn),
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
