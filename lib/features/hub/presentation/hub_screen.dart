import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/localized_names.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../l10n/app_localizations.dart';
import '../../calendar/presentation/screens/calendar_screen.dart';
import '../../hadith/presentation/hadith_navigation.dart';
import '../../quran/presentation/widgets/entrance_reveal.dart';
import 'widgets/daily_hadith_card.dart';
import 'widgets/hub_tile.dart';

/// "Discover" tab (PRD M8, docs/05 §3 `Hub`): Calendar and Hadiths side by
/// side, then the hadith of the day.
class HubScreen extends StatelessWidget {
  const HubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppScaffold(inShell: true, body: _HubBody());
  }
}

class _HubBody extends ConsumerWidget {
  const _HubBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final today = ref.watch(
      currentTimeProvider.select(
        (now) => DateTime(now.year, now.month, now.day),
      ),
    );
    final date =
        '${localizedWeekdayFull(lang, today.weekday)} ${today.day} '
        '${localizedMonth(lang, today.month)} ${today.year}';
    final sections = [
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: HubTile(
                icon: Icons.calendar_month_rounded,
                color: palette.accentNext,
                title: l10n.calendar,
                subtitle: l10n.calendarSubtitle,
                onTap: () => unawaited(
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const CalendarScreen(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.cardGap),
            Expanded(
              child: HubTile(
                icon: Icons.auto_stories_rounded,
                color: palette.accentPositive,
                title: l10n.hadith,
                subtitle: l10n.hadithSubtitle,
                onTap: () => unawaited(openHadithHome(context, ref)),
              ),
            ),
          ],
        ),
      ),
      const DailyHadithCard(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTopBar.tab(title: l10n.explore, subtitle: date),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenMargin,
              AppSpacing.space8,
              AppSpacing.screenMargin,
              AppSpacing.space24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < sections.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.space16),
                  EntranceReveal(
                    index: i + 1,
                    enabled: true,
                    child: sections[i],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
