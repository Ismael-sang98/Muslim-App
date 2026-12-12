import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/favorites_notifier.dart';
import '../../application/quran_providers.dart';
import '../../domain/surah.dart';
import '../../domain/verse.dart';
import 'quran_sheet.dart';

/// Long press on a verse (PRD M9.6): favourite, copy Arabic, copy
/// translation. Copies are confirmed by a snackbar.
Future<void> showVerseActions(
  BuildContext context, {
  required Verse verse,
  required Surah surah,
}) => showQuranSheet<void>(
  context,
  builder: (_) => _VerseActions(verse: verse, surah: surah, host: context),
);

class _VerseActions extends ConsumerWidget {
  const _VerseActions({
    required this.verse,
    required this.surah,
    required this.host,
  });

  final Verse verse;
  final Surah surah;

  /// The reader, which shows the snackbar once the sheet is closed.
  final BuildContext host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final lang = ref.watch(selectedQuranLanguageProvider);
    final isFavorite = ref.watch(
      favoritesProvider.select(
        (favorites) => favorites.any((f) => f.verseKey == verse.verseKey),
      ),
    );
    final translation = verse.translationIn(lang);

    Future<void> copy(String text) async {
      Navigator.of(context).pop();
      await Clipboard.setData(ClipboardData(text: text));
      if (!host.mounted) return;
      ScaffoldMessenger.of(host)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.copied)));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenMargin,
          ),
          child: Text(
            l10n.verseLabel(surah.nameSimple, verse.verseNumber),
            style: AppTypography.titleSmall.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.space8),
        _Action(
          icon: isFavorite
              ? Icons.bookmark_remove_rounded
              : Icons.bookmark_add_rounded,
          label: isFavorite ? l10n.removeFromFavorites : l10n.addToFavorites,
          onTap: () {
            Navigator.of(context).pop();
            unawaited(
              ref
                  .read(favoritesProvider.notifier)
                  .toggle(
                    verse: verse,
                    surahName: surah.nameSimple,
                    lang: lang,
                  ),
            );
          },
        ),
        _Action(
          icon: Icons.content_copy_rounded,
          label: l10n.copyArabic,
          onTap: () => unawaited(copy(verse.arabic)),
        ),
        if (translation.isNotEmpty)
          _Action(
            icon: Icons.translate_rounded,
            label: l10n.copyTranslation,
            onTap: () => unawaited(copy(translation)),
          ),
        const SizedBox(height: AppSpacing.space8),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenMargin,
      ),
      leading: Icon(icon, color: palette.accentPositive),
      title: Text(
        label,
        style: AppTypography.bodyLarge.copyWith(color: palette.textPrimary),
      ),
      onTap: onTap,
    );
  }
}
