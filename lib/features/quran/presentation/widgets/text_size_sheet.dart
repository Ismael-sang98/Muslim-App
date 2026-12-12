import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/quran_reading_prefs_notifier.dart';
import '../../domain/reading_rules.dart';
import 'quran_sheet.dart';

/// « Aa » of the reader (ADR 0004): A− / A+ with a live preview of the
/// Arabic and translation sizes (PRD M9.4, §5.14).
Future<void> showTextSizeSheet(BuildContext context) =>
    showQuranSheet<void>(context, builder: (_) => const _TextSizeSheet());

class _TextSizeSheet extends ConsumerWidget {
  const _TextSizeSheet();

  static const String _sample = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final size = ref.watch(arabicFontSizeProvider);
    final notifier = ref.read(arabicFontSizeProvider.notifier);
    final duration = AppMotion.of(context, AppMotion.fast);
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
            duration: duration,
            curve: AppMotion.curve,
            builder: (context, animated, _) => Text(
              _sample,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: AppTypography.arabicVerse(
                size: animated,
              ).copyWith(color: palette.textPrimary),
            ),
          ),
          Text(
            l10n.bismillahTranslation,
            textAlign: TextAlign.center,
            style: AppTypography.bodyLarge.copyWith(
              fontSize: translationFontSize(size),
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.space24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: l10n.decreaseTextSize,
                onPressed: size > ArabicFontSize.min ? notifier.decrease : null,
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
                onPressed: size < ArabicFontSize.max ? notifier.increase : null,
                icon: const Icon(Icons.text_increase_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
