import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../hadith/application/hadith_edition_notifier.dart';
import '../../../hadith/domain/hadith_rules.dart';
import '../../../hadith/presentation/hadith_navigation.dart';
import '../../../hadith/presentation/widgets/hadith_card.dart';

/// Hadith of the day (PRD M8.2, §5.9): opens Bukhari filtered on its
/// number. Skeleton while loading; hidden on error or without hadiths.
class DailyHadithCard extends ConsumerWidget {
  const DailyHadithCard({super.key});

  static const double _skeletonHeight = 168;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daily = ref.watch(dailyHadithProvider);
    return AnimatedSwitcher(
      duration: AppMotion.of(context, AppMotion.standard),
      switchInCurve: AppMotion.curve,
      switchOutCurve: AppMotion.exitCurve,
      child: switch (daily) {
        AsyncData(value: final value?) => _Card(
          key: const ValueKey('daily'),
          number: value.hadith.number,
          text: value.hadith.text,
          grade: value.hadith.grade,
          collectionName: value.collectionName,
        ),
        AsyncLoading() => const LoadingSkeleton(
          key: ValueKey('loading'),
          height: _skeletonHeight,
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({
    super.key,
    required this.number,
    required this.text,
    required this.grade,
    required this.collectionName,
  });

  final int number;
  final String text;
  final String grade;
  final String collectionName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final palette = AppPalette.of(context);
    return PressableScale(
      child: Semantics(
        button: true,
        child: GlassCard(
          padding: EdgeInsets.zero,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              onTap: () => openHadithHome(
                context,
                ref,
                initialCollection: defaultHadithCollection,
                initialQuery: '$number',
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.cardPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.hadithOfTheDay.toUpperCase(),
                      style: AppTypography.overline.copyWith(
                        color: palette.accentPositive,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space12),
                    Text(
                      text,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.start,
                      style: AppTypography.body.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$collectionName · '
                            '${l10n.hadithNumber(number)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        if (grade.isNotEmpty) HadithGrade(grade: grade),
                      ],
                    ),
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
