import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/surah.dart';
import '../quran_navigation.dart';
import 'surah_number_badge.dart';

/// One surah of the list: number diamond, Latin name and meaning, Arabic
/// name and verse count (docs/05 §3 QuranHome). Opens the reader.
class SurahTile extends StatelessWidget {
  const SurahTile({super.key, required this.surah, this.heroEnabled = true});

  final Surah surah;

  /// Off where the same surah can appear twice on screen.
  final bool heroEnabled;

  static const double minHeight = AppSpacing.controlHeight + AppSpacing.space16;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final meaning = surah.meaningIn(
      Localizations.localeOf(context).languageCode,
    );
    return InkWell(
      onTap: () => openSurah(context, surah),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
            vertical: AppSpacing.space8,
          ),
          child: Row(
            children: [
              SurahNumberBadge(
                number: surah.id,
                heroTag: heroEnabled
                    ? SurahNumberBadge.surahTag(surah.id)
                    : null,
              ),
              const SizedBox(width: AppSpacing.space16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      surah.nameSimple,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleSmall.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    if (meaning.isNotEmpty)
                      Text(
                        meaning,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    surah.nameArabic,
                    textDirection: TextDirection.rtl,
                    style: AppTypography.arabicTitle.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  Text(
                    l10n.versesCount(surah.versesCount),
                    style: AppTypography.caption.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
