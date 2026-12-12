import 'package:flutter/material.dart';

import '../../../../core/widgets/segmented_choice.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/download_rules.dart';

/// All / downloaded / not downloaded (PRD M11.1).
class DownloadFilters extends StatelessWidget {
  const DownloadFilters({
    super.key,
    required this.filter,
    required this.onChanged,
  });

  final DownloadFilter filter;
  final ValueChanged<DownloadFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SegmentedChoice<DownloadFilter>(
      options: [
        ChoiceOption(DownloadFilter.all, l10n.allSurahs),
        ChoiceOption(DownloadFilter.downloaded, l10n.downloaded),
        ChoiceOption(DownloadFilter.notDownloaded, l10n.notDownloaded),
      ],
      selected: filter,
      onSelected: onChanged,
    );
  }
}
