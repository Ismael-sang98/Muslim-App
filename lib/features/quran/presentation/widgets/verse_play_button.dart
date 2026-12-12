import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../full_surah_audio_provider.dart';
import '../../verse_audio_provider.dart';

/// Plays a verse and the following ones (PRD M10.1); pauses or resumes the
/// verse already playing. Stops the full-surah mode first (M10.3).
class VersePlayButton extends ConsumerWidget {
  const VersePlayButton({
    super.key,
    required this.verseKey,
    required this.verseNumber,
    required this.surahId,
    required this.surahName,
    required this.verseOrder,
  });

  final String verseKey;
  final int verseNumber;
  final int surahId;
  final String surahName;
  final List<String> verseOrder;

  static const double _discAlpha = 0.14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final playback = ref.watch(
      audioProvider.select((audio) {
        final current = audio.currentVerseKey == verseKey;
        return (
          current: current,
          loading: current && audio.isLoading,
          playing: current && audio.isPlaying,
        );
      }),
    );
    final reciterId = ref.watch(selectedReciterProvider);
    final urls = ref.watch(chapterAudioProvider((surahId, reciterId)));
    final busy = playback.loading || (urls.isLoading && !playback.current);
    final tooltip = playback.playing
        ? l10n.pauseAudio
        : playback.current
        ? l10n.resumeAudio
        : l10n.playVerse(verseNumber);

    Future<void> onPressed() async {
      if (playback.current) {
        await ref.read(audioProvider.notifier).togglePause();
        return;
      }
      final resolved = urls.valueOrNull;
      if (resolved == null) return;
      await ref.read(fullSurahAudioProvider.notifier).stop();
      await ref
          .read(audioProvider.notifier)
          .playChapter(
            startVerseKey: verseKey,
            chapterId: surahId,
            reciterId: reciterId,
            surahName: surahName,
            urls: resolved,
            verseOrder: verseOrder,
          );
    }

    return IconButton(
      tooltip: tooltip,
      onPressed: busy ? null : () => unawaited(onPressed()),
      style: IconButton.styleFrom(
        backgroundColor: playback.current
            ? palette.accentPositive
            : palette.accentPositive.withValues(alpha: _discAlpha),
        disabledBackgroundColor: palette.accentPositive.withValues(
          alpha: _discAlpha,
        ),
        minimumSize: const Size.square(AppSpacing.space40),
      ),
      icon: busy
          ? SizedBox.square(
              dimension: AppIconSize.sm,
              child: CircularProgressIndicator(
                strokeWidth: AppSpacing.space2,
                color: palette.accentPositive,
              ),
            )
          : Icon(
              playback.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: playback.current
                  ? palette.buttonFilledFg
                  : palette.accentPositive,
            ),
    );
  }
}
