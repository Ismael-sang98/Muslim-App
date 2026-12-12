import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_card.dart';
import '../../../../core/widgets/loading_skeleton.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/full_surah_audio_notifier.dart';
import '../../application/quran_audio_providers.dart';
import '../../domain/audio_catalog.dart';
import 'quran_sheet.dart';

/// Surah reciter of the audio screen (docs/05 §3 QuranAudio): a glass row
/// naming the current reciter that opens the reciter list.
class ReciterSelector extends ConsumerWidget {
  const ReciterSelector({super.key});

  static const double _iconTileAlpha = 0.14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final reciters = ref.watch(chapterRecitersProvider);
    final selectedId = ref.watch(chapterReciterProvider);
    return reciters.when(
      loading: () => const LoadingSkeleton(height: AppSpacing.controlHeight),
      error: (_, _) => _RetryRow(
        message: l10n.connectionError,
        onRetry: () => ref.invalidate(chapterRecitersProvider),
      ),
      data: (list) {
        final name = _nameOf(list, selectedId);
        return PressableScale(
          child: Semantics(
            button: true,
            label: '${l10n.reciter}, $name',
            excludeSemantics: true,
            child: GlassCard(
              padding: EdgeInsets.zero,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  onTap: list.isEmpty
                      ? null
                      : () => unawaited(_pick(context, list)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.cardPadding,
                      vertical: AppSpacing.space12,
                    ),
                    child: Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: palette.accentPositive.withValues(
                              alpha: _iconTileAlpha,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.space8),
                            child: Icon(
                              Icons.record_voice_over_rounded,
                              size: AppIconSize.md,
                              color: palette.accentPositive,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.reciter,
                                style: AppTypography.caption.copyWith(
                                  color: palette.textMuted,
                                ),
                              ),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.titleSmall.copyWith(
                                  color: palette.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.unfold_more_rounded,
                          color: palette.accentPositive,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static String _nameOf(List<ChapterReciter> reciters, int? id) {
    for (final reciter in reciters) {
      if (reciter.id == id) return reciter.name;
    }
    return '';
  }

  Future<void> _pick(BuildContext context, List<ChapterReciter> reciters) =>
      showQuranSheet<void>(
        context,
        tall: true,
        builder: (_) => _ReciterList(reciters: reciters),
      );
}

class _ReciterList extends ConsumerWidget {
  const _ReciterList({required this.reciters});

  final List<ChapterReciter> reciters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final selected = ref.watch(chapterReciterProvider);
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
            AppLocalizations.of(context).reciter,
            style: AppTypography.title.copyWith(color: palette.textPrimary),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: reciters.length,
            itemBuilder: (context, index) {
              final reciter = reciters[index];
              final isSelected = reciter.id == selected;
              return ListTile(
                selected: isSelected,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenMargin,
                ),
                title: Text(
                  reciter.name,
                  style: AppTypography.bodyLarge.copyWith(
                    color: isSelected
                        ? palette.accentPositive
                        : palette.textPrimary,
                  ),
                ),
                trailing: isSelected
                    ? Icon(
                        Icons.check_circle_rounded,
                        color: palette.accentPositive,
                      )
                    : null,
                onTap: () async {
                  Navigator.of(context).pop();
                  if (isSelected) return;
                  await ref.read(fullSurahAudioProvider.notifier).stop();
                  await ref
                      .read(chapterReciterProvider.notifier)
                      .select(reciter.id);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Compact « connection error · retry » row.
class _RetryRow extends StatelessWidget {
  const _RetryRow({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return GlassCard(
      padding: const EdgeInsets.only(left: AppSpacing.cardPadding),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, color: palette.textMuted),
          const SizedBox(width: AppSpacing.space12),
          Expanded(
            child: Text(
              message,
              style: AppTypography.body.copyWith(color: palette.textSecondary),
            ),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context).retry,
            icon: Icon(Icons.refresh_rounded, color: palette.accentPositive),
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
