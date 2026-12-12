import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/full_surah_bookmark.dart';
import 'quran_search_field.dart';
import 'reciter_selector.dart';
import 'resume_listening_card.dart';

/// Top of the audio screen: reciter, « resume listening » (folded away
/// while a surah plays) and the surah search.
class AudioScreenHeader extends StatelessWidget {
  const AudioScreenHeader({
    super.key,
    required this.bookmark,
    required this.resuming,
    required this.onResume,
    required this.search,
    required this.onSearchChanged,
    required this.onSearchCleared,
  });

  /// `null` hides the resume card.
  final FullSurahResumeBookmark? bookmark;
  final bool resuming;
  final ValueChanged<FullSurahResumeBookmark> onResume;
  final TextEditingController search;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onSearchCleared;

  @override
  Widget build(BuildContext context) {
    final resume = bookmark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenMargin),
      child: Column(
        children: [
          const ReciterSelector(),
          AnimatedSize(
            duration: AppMotion.of(context, AppMotion.standard),
            curve: AppMotion.curve,
            child: resume == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.cardGap),
                    child: ResumeListeningCard(
                      bookmark: resume,
                      isLoading: resuming,
                      onTap: () => onResume(resume),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          QuranSearchField(
            controller: search,
            hintText: AppLocalizations.of(context).surahSearchHint,
            onChanged: onSearchChanged,
            onClear: onSearchCleared,
          ),
          const SizedBox(height: AppSpacing.space8),
        ],
      ),
    );
  }
}
