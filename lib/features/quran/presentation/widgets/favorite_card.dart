import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/quran_user_data.dart';

/// A favourite verse: reference, Arabic (`arabicCard`), the translation
/// stored with it, and a remove button. A tap opens the verse.
class FavoriteCard extends StatelessWidget {
  const FavoriteCard({
    super.key,
    required this.favorite,
    required this.onOpen,
    required this.onRemove,
  });

  final QuranFavorite favorite;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  static const int _arabicLines = 3;
  static const int _translationLines = 3;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadius.xl);
    return GlassCard(
      blur: GlassCard.blurSubtle,
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.cardPadding,
              AppSpacing.space4,
              AppSpacing.space4,
              AppSpacing.cardPadding,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.bookmark_rounded,
                      size: AppIconSize.sm,
                      color: palette.accentPositive,
                    ),
                    const SizedBox(width: AppSpacing.space8),
                    Expanded(
                      child: Text(
                        l10n.verseLabel(
                          favorite.surahName,
                          favorite.verseNumber,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          color: palette.accentPositive,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.removeFromFavorites,
                      onPressed: onRemove,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.space12),
                  child: Text(
                    favorite.arabic,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    maxLines: _arabicLines,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.arabicCard.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (favorite.translation.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.space8),
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.space12),
                    child: Text(
                      favorite.translation,
                      maxLines: _translationLines,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
