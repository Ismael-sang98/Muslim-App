import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/app_exception.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/prayer_row.dart';
import '../../application/prayer_providers.dart';
import '../../domain/data_freshness.dart';
import '../../domain/prayer_data_state.dart';
import 'daily_verse_card.dart';
import 'exact_alarm_banner.dart';
import 'home_header.dart';
import 'next_prayer_card.dart';
import 'qibla_entry_button.dart';
import 'today_prayers_list.dart';

/// Body of the home screen for each `PrayerDataState` (docs/05 §3).
class PrayerHomeBody extends ConsumerWidget {
  const PrayerHomeBody({
    super.key,
    required this.districtId,
    required this.cityName,
  });

  final String districtId;
  final String cityName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(prayerDataProvider(districtId));
    return switch (state) {
      PrayerDataLoading() => const _HomeSkeleton(),
      PrayerDataError(reason: PrayerDataErrorReason.noCity) => const ErrorState(
        error: DomainException(AppErrorCode.prayerNoCity),
      ),
      PrayerDataError(reason: PrayerDataErrorReason.noData) => ErrorState(
        error: const DomainException(AppErrorCode.prayerNoData),
        onRetry: () =>
            ref.read(prayerDataProvider(districtId).notifier).refresh(),
      ),
      PrayerDataLoaded() => _HomeContent(
        districtId: districtId,
        cityName: cityName,
        loaded: state,
      ),
    };
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({
    required this.districtId,
    required this.cityName,
    required this.loaded,
  });

  final String districtId;
  final String cityName;
  final PrayerDataLoaded loaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final now = ref.watch(currentTimeProvider);
    final today = ref.watch(todayPrayerTimesProvider(districtId));
    final next = ref.watch(nextPrayerProvider(districtId));
    final current = ref.watch(currentPrayerProvider(districtId));
    final sections = <Widget>[
      if (next != null)
        NextPrayerCard(
          next: next,
          today: today,
          now: now,
          current: current,
          following: ref.watch(followingPrayerProvider(districtId)),
        )
      // No next marker published yet (end of the cached range): the day's
      // prayers stay visible without the hero.
      else if (today != null)
        GlassCard(
          blur: GlassCard.blurSubtle,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space12),
          child: TodayPrayersList(
            today: today,
            now: now,
            current: current,
            next: null,
            pinned: null,
          ),
        ),
      const QiblaEntryButton(),
      const DailyVerseCard(),
    ];

    return Column(
      children: [
        const ExactAlarmBanner(),
        HomeHeader(
          today: today,
          now: now,
          cityName: cityName,
          showOffline:
              loaded.lastRequestFailed &&
              loaded.freshness != DataFreshness.fresh,
        ),
        Expanded(
          child: _TopFade(
            child: RefreshIndicator(
              color: palette.accentNext,
              backgroundColor: palette.surface,
              onRefresh: () =>
                  ref.read(prayerDataProvider(districtId).notifier).refresh(),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenMargin,
                  AppSpacing.space16,
                  AppSpacing.screenMargin,
                  AppSpacing.space24,
                ),
                itemCount: sections.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.cardGap),
                itemBuilder: (context, index) => sections[index]
                    .animate(
                      delay: AppMotion.of(context, AppMotion.stagger(index)),
                    )
                    .fadeIn(
                      duration: AppMotion.of(context, AppMotion.entrance),
                      curve: AppMotion.curve,
                    )
                    .slideY(
                      begin: AppMotion.entranceRise,
                      end: 0,
                      duration: AppMotion.of(context, AppMotion.entrance),
                      curve: AppMotion.curve,
                    ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Content scrolling under the fixed header fades out over `space16`
/// instead of being cut sharply (ADR 0004).
class _TopFade extends StatelessWidget {
  const _TopFade({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const [Colors.transparent, Colors.black],
        stops: [0, AppSpacing.space16 / bounds.height],
      ).createShader(bounds),
      child: child,
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  static const double _heroHeight = 280;
  static const double _verseHeight = 240;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenMargin),
      children: const [
        LoadingSkeleton(height: _heroHeight),
        SizedBox(height: AppSpacing.cardGap),
        LoadingSkeleton(height: PrayerRow.height + AppSpacing.space24),
        SizedBox(height: AppSpacing.cardGap),
        LoadingSkeleton(height: _verseHeight),
      ],
    );
  }
}
