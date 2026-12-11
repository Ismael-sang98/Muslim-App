import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/utils/localized_names.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/prayer_clock.dart';

/// Hero of the home screen: next prayer name, its time and a per-second
/// countdown (docs/05 §2 `NextPrayerCard`). Screen readers get one label
/// that changes once a minute (A11Y-03).
class NextPrayerCard extends ConsumerStatefulWidget {
  const NextPrayerCard({super.key, required this.next});

  final NextPrayer next;

  @override
  ConsumerState<NextPrayerCard> createState() => _NextPrayerCardState();
}

class _NextPrayerCardState extends ConsumerState<NextPrayerCard> {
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
    final duration = AppMotion.of(context, AppMotion.entrance);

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
            const SizedBox(height: AppSpacing.space8),
            Text(
              formatCountdown(_remaining),
              style: AppTypography.countdown.copyWith(
                color: palette.accentNext,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: duration, curve: AppMotion.curve);
  }
}
