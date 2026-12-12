import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/calendar_providers.dart';
import '../../domain/calendar_rules.dart';
import '../../domain/hijri_days.dart';
import '../hijri_labels.dart';
import '../widgets/calendar_month_header.dart';
import '../widgets/day_cell.dart';
import '../widgets/month_grid.dart';
import '../widgets/weekday_header.dart';

/// Monthly calendar (PRD M7, docs/05 §3 `Calendar`): ± 500 months around
/// the current one, swiped or stepped with the arrows.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  final PageController _pages = PageController(initialPage: calendarMonthRange);
  late final DateTime _now = ref.read(clockProvider)();
  int _page = calendarMonthRange;

  /// Page the arrows are heading to, so quick taps add up.
  int _target = calendarMonthRange;
  bool _stepping = false;

  /// Height taken by the card's padding, month header and weekday row.
  static const double _chromeHeight = 140;

  DateTime _monthOf(int page) =>
      calendarMonthAt(_now, page - calendarMonthRange);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _step(int delta) async {
    _target = (_target + delta).clamp(0, 2 * calendarMonthRange);
    final duration = AppMotion.of(context, AppMotion.page);
    if (duration == Duration.zero) return _pages.jumpToPage(_target);
    _stepping = true;
    await _pages.animateToPage(
      _target,
      duration: duration,
      curve: AppMotion.emphasizedCurve,
    );
    _stepping = false;
  }

  String _hijriSpan(DateTime month) {
    final span = hijriSpan(ref.watch(calendarMonthHijriProvider(month)));
    return hijriSpanLabel(AppLocalizations.of(context), span.first, span.last);
  }

  void _onPageChanged(int page) {
    if (!_stepping) _target = page;
    setState(() => _page = page);
  }

  @override
  Widget build(BuildContext context) {
    const last = 2 * calendarMonthRange;
    return AppScaffold(
      body: Column(
        children: [
          AppTopBar.page(title: AppLocalizations.of(context).calendar),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final rowHeight = calendarRowHeight(
                  constraints.maxHeight - _chromeHeight,
                );
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenMargin,
                    AppSpacing.space4,
                    AppSpacing.screenMargin,
                    AppSpacing.space16,
                  ),
                  child: GlassCard(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space4,
                      AppSpacing.space4,
                      AppSpacing.space4,
                      AppSpacing.space12,
                    ),
                    child: Column(
                      children: [
                        CalendarMonthHeader(
                          month: _monthOf(_page),
                          hijriSpan: _hijriSpan(_monthOf(_page)),
                          onPrevious: _page > 0
                              ? () => unawaited(_step(-1))
                              : null,
                          onNext: _page < last
                              ? () => unawaited(_step(1))
                              : null,
                        ),
                        const WeekdayHeader(),
                        SizedBox(
                          height: rowHeight * calendarWeeks,
                          child: PageView.builder(
                            controller: _pages,
                            itemCount: last + 1,
                            onPageChanged: _onPageChanged,
                            itemBuilder: (_, page) => MonthGrid(
                              month: _monthOf(page),
                              rowHeight: rowHeight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
