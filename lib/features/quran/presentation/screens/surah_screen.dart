import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/last_read_notifier.dart';
import '../../application/quran_providers.dart';
import '../../application/quran_reading_prefs_notifier.dart';
import '../../domain/surah.dart';
import '../../domain/verse.dart';
import '../../verse_audio_provider.dart';
import '../widgets/entrance_reveal.dart';
import '../widgets/reading_position_tracker.dart';
import '../widgets/reciter_sheet.dart';
import '../widgets/surah_header.dart';
import '../widgets/surah_nav_footer.dart';
import '../widgets/text_size_sheet.dart';
import '../widgets/verse_audio_bar.dart';
import '../widgets/verse_tile.dart';

/// Surah reader (docs/05 §3 SurahReader, PRD M9.4–9.5). Saves the position
/// on opening, after scrolling and on closing; follows the verse audio.
class SurahScreen extends ConsumerStatefulWidget {
  const SurahScreen({super.key, required this.surah, this.targetVerseNumber});

  final Surah surah;

  /// Verse to open at (already clamped), `null` for the beginning.
  final int? targetVerseNumber;

  @override
  ConsumerState<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends ConsumerState<SurahScreen> {
  late final LastReadNotifier _lastRead = ref.read(lastReadProvider.notifier);
  late final ReadingPositionTracker _tracker = ReadingPositionTracker(
    onSettled: (verse) => unawaited(_lastRead.updateVerse(verse)),
  );
  final RevealWindow _reveal = RevealWindow();
  bool _targetShown = false;
  List<Verse>? _orderSource;
  List<String> _order = const [];

  static const double _audioBarClearance =
      AppSpacing.space96 + AppSpacing.space40;

  Surah get _surah => widget.surah;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        _lastRead.open(
          surahId: _surah.id,
          surahName: _surah.nameSimple,
          verseNumber: widget.targetVerseNumber ?? 1,
        ),
      );
    });
  }

  @override
  void dispose() {
    _tracker
      ..flush()
      ..dispose();
    super.dispose();
  }

  List<String> _verseOrder(List<Verse> verses) {
    if (!identical(_orderSource, verses)) {
      _orderSource = verses;
      _order = [for (final verse in verses) verse.verseKey];
    }
    return _order;
  }

  void _replaceWith(Surah surah, {int? verseNumber}) {
    unawaited(
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              SurahScreen(surah: surah, targetVerseNumber: verseNumber),
        ),
      ),
    );
  }

  Future<void> _openAudioVerse() async {
    final audio = ref.read(audioProvider);
    final key = audio.currentVerseKey;
    final surahId = audio.chapterId;
    final verse = int.tryParse(key?.split(':').last ?? '');
    if (surahId == null || verse == null) return;
    if (surahId == _surah.id) {
      await _tracker.reveal(verse, duration: AppMotion.scroll);
      return;
    }
    final surah = await ref.read(surahProvider(surahId).future);
    if (surah != null && mounted) _replaceWith(surah, verseNumber: verse);
  }

  void _followAudio(AudioState? previous, AudioState next) {
    final nextSurah = next.chapterId;
    if (nextSurah != null &&
        nextSurah != _surah.id &&
        previous?.chapterId == _surah.id) {
      unawaited(
        ref.read(surahProvider(nextSurah).future).then((surah) {
          if (surah != null && mounted) _replaceWith(surah);
        }),
      );
      return;
    }
    final key = next.currentVerseKey;
    if (key != null &&
        nextSurah == _surah.id &&
        key != previous?.currentVerseKey) {
      final verse = int.tryParse(key.split(':').last);
      if (verse != null) {
        unawaited(
          _tracker.reveal(
            verse,
            duration: AppMotion.of(context, AppMotion.scroll),
          ),
        );
      }
    }
  }

  void _showTargetOnce() {
    final target = widget.targetVerseNumber;
    if (_targetShown || target == null || target <= 1) return;
    _targetShown = true;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(_tracker.reveal(target)),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AudioState>(audioProvider, _followAudio);
    final audioActive = ref.watch(audioProvider.select((a) => a.isActive));
    return AppScaffold(
      body: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          final palette = AppPalette.of(context);
          final meaning = _surah.meaningIn(
            Localizations.localeOf(context).languageCode,
          );
          return Column(
            children: [
              AppTopBar.page(
                title: _surah.nameSimple,
                subtitle: meaning.isEmpty ? null : meaning,
                actions: [
                  IconButton(
                    tooltip: l10n.reciter,
                    icon: Icon(
                      Icons.record_voice_over_rounded,
                      color: palette.textPrimary,
                    ),
                    onPressed: () => showReciterSheet(context),
                  ),
                  IconButton(
                    tooltip: l10n.textSize,
                    icon: Icon(
                      Icons.format_size_rounded,
                      color: palette.textPrimary,
                    ),
                    onPressed: () => showTextSizeSheet(context),
                  ),
                ],
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: _content(audioActive)),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: AnimatedSwitcher(
                        duration: AppMotion.of(context, AppMotion.standard),
                        switchInCurve: AppMotion.curve,
                        switchOutCurve: AppMotion.exitCurve,
                        transitionBuilder: (child, animation) =>
                            SlideTransition(
                              position: Tween<Offset>(
                                begin: const Offset(0, 1),
                                end: Offset.zero,
                              ).animate(animation),
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                        child: audioActive
                            ? VerseAudioBar(
                                onOpenVerse: () => unawaited(_openAudioVerse()),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _content(bool audioActive) {
    final arabicSize = ref.watch(arabicFontSizeProvider);
    final translationSize = ref.watch(translationFontSizeProvider);
    final lang = ref.watch(selectedQuranLanguageProvider);
    final surahs = ref.watch(chaptersProvider).valueOrNull ?? const <Surah>[];
    final neighbours = adjacentSurahs(surahs, _surah.id);
    return ref
        .watch(surahVersesProvider(_surah.id))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ErrorState(
            error: error,
            onRetry: () => ref.invalidate(surahVersesProvider(_surah.id)),
          ),
          data: (verses) {
            _showTargetOnce();
            _reveal.closeAfterFrame();
            final order = _verseOrder(verses);
            final animate = _reveal.isOpen && widget.targetVerseNumber == null;
            return ListView.builder(
              key: _tracker.viewportKey,
              controller: _tracker.controller,
              padding: EdgeInsets.only(
                bottom: audioActive ? _audioBarClearance : AppSpacing.space24,
              ),
              itemCount: verses.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return SurahHeader(surah: _surah, fontSize: arabicSize);
                }
                if (index == verses.length + 1) {
                  return SurahNavFooter(
                    previous: neighbours.previous,
                    next: neighbours.next,
                    onOpen: _replaceWith,
                  );
                }
                final verse = verses[index - 1];
                return EntranceReveal(
                  key: _tracker.keyFor(verse.verseNumber),
                  index: index,
                  enabled: animate,
                  child: VerseTile(
                    verse: verse,
                    surah: _surah,
                    translation: verse.translationIn(lang),
                    arabicSize: arabicSize,
                    translationSize: translationSize,
                    verseOrder: order,
                  ),
                );
              },
            );
          },
        );
  }
}
