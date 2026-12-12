import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../quran/presentation/widgets/quran_sheet.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../domain/hadith.dart';
import '../../domain/hadith_rules.dart';

/// Whether the hadith of [page] is saved, under the page's own edition.
bool watchIsFavorite(WidgetRef ref, HadithPage page) => ref.watch(
  hadithFavoritesProvider.select(
    (favorites) => favorites.any(
      (f) => f.edition == page.edition && f.number == page.hadith.number,
    ),
  ),
);

/// Saves or removes [page]'s hadith under its own edition (DEF-05).
void toggleFavorite(WidgetRef ref, HadithPage page) => unawaited(
  ref
      .read(hadithFavoritesProvider.notifier)
      .toggle(HadithFavorite.ofPage(page)),
);

/// Copies [page] with its reference, confirmed by a snackbar on [host].
Future<void> copyHadith(BuildContext host, HadithPage page) async {
  final l10n = AppLocalizations.of(host);
  await Clipboard.setData(
    ClipboardData(text: hadithShareText(page.collectionName, page.hadith)),
  );
  if (!host.mounted) return;
  ScaffoldMessenger.of(host)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.copied)));
}

Future<void> shareHadith(HadithPage page) => SharePlus.instance.share(
  ShareParams(text: hadithShareText(page.collectionName, page.hadith)),
);

/// Long press or « ⋯ » on a hadith card: favourite, copy, share.
Future<void> showHadithActions(BuildContext context, HadithPage page) =>
    showQuranSheet<void>(
      context,
      builder: (_) => _HadithActions(page: page, host: context),
    );

class _HadithActions extends ConsumerWidget {
  const _HadithActions({required this.page, required this.host});

  final HadithPage page;

  /// The list, which shows the snackbar once the sheet is closed.
  final BuildContext host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final isFavorite = watchIsFavorite(ref, page);
    void run(VoidCallback action) {
      Navigator.of(context).pop();
      action();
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
            '${page.collectionName} · ${l10n.hadithNumber(page.hadith.number)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleSmall.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.space8),
        _Action(
          icon: isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
          label: isFavorite ? l10n.removeFromFavorites : l10n.addToFavorites,
          onTap: () => run(() => toggleFavorite(ref, page)),
        ),
        _Action(
          icon: Icons.content_copy_rounded,
          label: l10n.copy,
          onTap: () => run(() => unawaited(copyHadith(host, page))),
        ),
        _Action(
          icon: Icons.ios_share_rounded,
          label: l10n.share,
          onTap: () => run(() => unawaited(shareHadith(page))),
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
