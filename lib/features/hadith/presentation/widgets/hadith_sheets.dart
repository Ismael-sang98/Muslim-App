import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../quran/presentation/widgets/quran_sheet.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../domain/hadith.dart';
import '../../domain/hadith_rules.dart';

/// Chapters of the collection; the chosen one is returned.
Future<HadithSection?> showHadithChapters(
  BuildContext context,
  List<HadithSection> sections,
) => showQuranSheet<HadithSection>(
  context,
  tall: true,
  builder: (_) => _ChaptersSheet(sections: sections),
);

/// A− / A+ of the hadith texts, previewed live on [sample] (a hadith of the
/// list) or the hadith subtitle.
Future<void> showHadithTextSize(BuildContext context, {String? sample}) =>
    showQuranSheet<void>(
      context,
      builder: (_) => _TextSizeSheet(sample: sample),
    );

class _ChaptersSheet extends StatelessWidget {
  const _ChaptersSheet({required this.sections});

  final List<HadithSection> sections;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenMargin,
            0,
            AppSpacing.screenMargin,
            AppSpacing.space8,
          ),
          child: Text(
            l10n.chapters,
            style: AppTypography.title.copyWith(color: palette.textPrimary),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: sections.length,
            itemBuilder: (context, index) {
              final section = sections[index];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin,
                ),
                title: Text(
                  section.name,
                  style: AppTypography.body.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                trailing: Text(
                  '${section.first}–${section.last}',
                  style: AppTypography.caption.copyWith(
                    color: palette.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                onTap: () => Navigator.of(context).pop(section),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _TextSizeSheet extends ConsumerWidget {
  const _TextSizeSheet({this.sample});

  final String? sample;

  static const int _sampleLines = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final size = ref.watch(hadithFontSizeProvider);
    final notifier = ref.read(hadithFontSizeProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        0,
        AppSpacing.screenMargin,
        AppSpacing.space16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.textSize,
            style: AppTypography.title.copyWith(color: palette.textPrimary),
          ),
          const SizedBox(height: AppSpacing.space16),
          TweenAnimationBuilder<double>(
            tween: Tween(end: size),
            duration: AppMotion.of(context, AppMotion.fast),
            curve: AppMotion.curve,
            builder: (context, animated, _) => Text(
              sample ?? l10n.hadithSubtitle,
              maxLines: _sampleLines,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body.copyWith(
                fontSize: animated,
                color: palette.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.space24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: l10n.decreaseTextSize,
                onPressed: size > HadithFontSize.min ? notifier.decrease : null,
                icon: const Icon(Icons.text_decrease_rounded),
              ),
              SizedBox(
                width: AppSpacing.space96,
                child: Text(
                  size.round().toString(),
                  textAlign: TextAlign.center,
                  style: AppTypography.titleLarge.copyWith(
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: l10n.increaseTextSize,
                onPressed: size < HadithFontSize.max ? notifier.increase : null,
                icon: const Icon(Icons.text_increase_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
