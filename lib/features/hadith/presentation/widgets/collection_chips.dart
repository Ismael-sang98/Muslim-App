import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/hadith_editions.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../application/hadith_edition_notifier.dart';

/// The eight collections, one selectable chip each. A collection missing in
/// the app language carries an « EN » mark (PRD M12.1).
class CollectionChips extends ConsumerWidget {
  const CollectionChips({super.key});

  static const double _height = AppSpacing.space40;
  static const double _centered = 0.5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(hadithCollectionProvider);
    final lang = ref.watch(hadithLanguageProvider);
    return SizedBox(
      height: _height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenMargin,
        ),
        itemCount: hadithCollections.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.space8),
        itemBuilder: (context, index) {
          final collection = hadithCollections[index];
          return _CollectionChip(
            label: hadithCollectionNames[collection] ?? collection,
            selected: collection == selected,
            englishOnly: editionFor(lang, collection) == null,
            onTap: () {
              ref.read(hadithCollectionProvider.notifier).select(collection);
              // Brings a chip cut by the edge fully into view.
              unawaited(
                Scrollable.ensureVisible(
                  context,
                  alignment: _centered,
                  duration: AppMotion.of(context, AppMotion.standard),
                  curve: AppMotion.curve,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CollectionChip extends StatelessWidget {
  const _CollectionChip({
    required this.label,
    required this.selected,
    required this.englishOnly,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool englishOnly;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadius.pill);
    final foreground = selected ? palette.buttonFilledFg : palette.textPrimary;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.fast),
        curve: AppMotion.curve,
        decoration: BoxDecoration(
          color: selected ? palette.buttonFilledBg : palette.glassFill,
          borderRadius: radius,
          border: Border.all(
            color: selected ? palette.buttonFilledBg : palette.glassBorder,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space16,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTypography.label.copyWith(color: foreground),
                  ),
                  if (englishOnly) ...[
                    const SizedBox(width: AppSpacing.space6),
                    Tooltip(
                      message: l10n.hadithEnglishOnly,
                      child: Text(
                        l10n.hadithEnglishBadge,
                        style: AppTypography.caption.copyWith(
                          color: selected ? foreground : palette.accentPositive,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
