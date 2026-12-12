import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../quran/presentation/widgets/quran_search_field.dart';
import '../../application/hadith_browse_notifiers.dart';

/// Search of the current collection, by text or hadith number.
class HadithSearchBar extends ConsumerWidget {
  const HadithSearchBar({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(hadithQueryProvider.notifier);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
      child: QuranSearchField(
        controller: controller,
        hintText: AppLocalizations.of(context).hadithSearchHint,
        onChanged: notifier.update,
        onClear: () {
          controller.clear();
          notifier.clear();
        },
      ),
    );
  }
}
