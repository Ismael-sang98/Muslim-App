import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/quran_audio_providers.dart';
import '../../application/verse_audio_notifier.dart';
import 'quran_sheet.dart';

/// Verse reciter picker of the reader (GLOSSARY `verseReciter`).
Future<void> showReciterSheet(BuildContext context) => showQuranSheet<void>(
  context,
  tall: true,
  builder: (_) => const _ReciterSheet(),
);

class _ReciterSheet extends ConsumerWidget {
  const _ReciterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final selected = ref.watch(verseReciterProvider);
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
            l10n.reciter,
            style: AppTypography.title.copyWith(color: palette.textPrimary),
          ),
        ),
        Expanded(
          child: ref
              .watch(verseRecitersProvider)
              .when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ErrorState(
                  error: error,
                  onRetry: () => ref.invalidate(verseRecitersProvider),
                ),
                data: (reciters) => ListView.builder(
                  itemCount: reciters.length,
                  itemBuilder: (context, index) {
                    final reciter = reciters[index];
                    final id = reciter.id;
                    final style = reciter.style;
                    final isSelected = id == selected;
                    return ListTile(
                      selected: isSelected,
                      selectedColor: palette.accentPositive,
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
                      subtitle: style.isEmpty
                          ? null
                          : Text(
                              style,
                              style: AppTypography.caption.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: palette.accentPositive,
                            )
                          : null,
                      onTap: () {
                        unawaited(ref.read(verseAudioProvider.notifier).stop());
                        unawaited(
                          ref.read(verseReciterProvider.notifier).select(id),
                        );
                        Navigator.of(context).pop();
                      },
                    );
                  },
                ),
              ),
        ),
      ],
    );
  }
}
