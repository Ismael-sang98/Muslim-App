import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/quran_colors.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../l10n/app_localizations.dart';
import 'full_surah_audio_provider.dart';
import 'quran_error_message.dart';
import 'quran_provider.dart';

class SurahScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> chapter;
  final int? targetVerseNumber;

  const SurahScreen({super.key, required this.chapter, this.targetVerseNumber});

  @override
  ConsumerState<SurahScreen> createState() => _SurahScreenState();
}

class _SurahScreenState extends ConsumerState<SurahScreen>
    with TickerProviderStateMixin {
  late final ScrollController _scrollController;
  late final AnimationController _enterController;
  int _lastSavedVerseNumber = 1;
  late final bool _showBismillah;
  final Map<String, GlobalKey> _verseKeys = {};
  int? _targetVerseNumber;
  bool _hasScrolled = false;
  bool _audioNavigationPending = false;
  double _listCacheExtent = 250.0;
  List<Map<String, dynamic>>? _verseOrderSource;
  List<String> _cachedVerseOrder = const [];
  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();

    final chapterId = widget.chapter['id'] as int;
    _showBismillah = chapterId != 9;
    final surahName = widget.chapter['name_simple'] as String? ?? '';

    // Pre-position the controller so the ListView renders near the target verse
    // on first attach, making the GlobalKey available for _scrollToVerse.
    final versesCount = widget.chapter['verses_count'] as int? ?? 1;
    final target = widget.targetVerseNumber?.clamp(1, versesCount);
    _targetVerseNumber = target;
    _lastSavedVerseNumber = target ?? 1;
    final bismillahOffset = _showBismillah ? 280.0 : 0.0;
    if (target != null && target > 1) {
      // Keep only a small window around the estimated resume position. The old
      // target-dependent value could retain dozens of heavy verse cards at
      // once on long surahs such as Al-Baqarah.
      _listCacheExtent = 1200.0;
    }
    _scrollController = ScrollController(
      initialScrollOffset: (target != null && target > 1)
          ? ((target - 1) * 280.0 + bismillahOffset).clamp(
              0.0,
              double.maxFinite,
            )
          : 0.0,
    );

    _enterController = AnimationController(
      vsync: this,
      duration: AppMotion.entrance,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(lastReadProvider.notifier)
          .save(
            surahId: chapterId,
            surahName: surahName,
            verseNumber: _targetVerseNumber ?? 1,
          );
      _enterController.forward();
    });

    // Debounced scroll tracking: uses actual rendered GlobalKeys instead of
    // pixel division, so the saved verse is always accurate regardless of
    // variable card heights or a large initialScrollOffset.
    _scrollController.addListener(() {
      _saveTimer?.cancel();
      _saveTimer = Timer(
        const Duration(milliseconds: 400),
        _saveCurrentPosition,
      );
    });
  }

  // Finds the rendered verse whose top edge is closest to the AppBar bottom
  // and saves it as the "last read" position.
  void _saveCurrentPosition() {
    if (!mounted) return;
    int? bestNum;
    double bestDist = double.maxFinite;
    for (final entry in _verseKeys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null) continue;
      final rb = ctx.findRenderObject() as RenderBox?;
      if (rb == null) continue;
      final y = rb.localToGlobal(Offset.zero).dy;
      final dist = (y - kToolbarHeight).abs();
      if (dist < bestDist) {
        bestDist = dist;
        final parts = entry.key.split(':');
        if (parts.length >= 2) bestNum = int.tryParse(parts[1]);
      }
    }
    if (bestNum != null) {
      if (bestNum != _lastSavedVerseNumber) {
        _lastSavedVerseNumber = bestNum;
        ref.read(lastReadProvider.notifier).updateVerseNumber(bestNum);
      }
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _saveCurrentPosition();
    _scrollController.dispose();
    _enterController.dispose();
    super.dispose();
  }

  void _navigateToChapter(
    Map<String, dynamic> chapter, {
    int? targetVerseNumber,
  }) {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) =>
            SurahScreen(chapter: chapter, targetVerseNumber: targetVerseNumber),
        transitionsBuilder: (_, animation, _, child) =>
            AppMotion.fadeSlideTransition(animation: animation, child: child),
        transitionDuration: AppMotion.page,
        reverseTransitionDuration: AppMotion.page,
      ),
    );
  }

  Future<void> _followAudioToChapter(int chapterId) async {
    if (_audioNavigationPending) return;
    _audioNavigationPending = true;
    try {
      final chapters = await ref.read(chaptersProvider.future);
      if (!mounted) return;
      final index = chapters.indexWhere(
        (chapter) => chapter['id'] == chapterId,
      );
      if (index < 0) return;
      _navigateToChapter(chapters[index]);
    } finally {
      _audioNavigationPending = false;
    }
  }

  Future<void> _openAudioVerse(AudioState audio) async {
    final verseKey = audio.currentVerseKey;
    final audioChapterId = audio.chapterId;
    if (verseKey == null || audioChapterId == null) return;
    final verseNumber = int.tryParse(verseKey.split(':').last);
    if (verseNumber == null) return;

    final currentChapterId = widget.chapter['id'] as int;
    if (audioChapterId == currentChapterId &&
        _verseKeys[verseKey]?.currentContext != null) {
      await _scrollToVerse(verseKey);
      return;
    }

    final chapters = await ref.read(chaptersProvider.future);
    if (!mounted) return;
    final index = chapters.indexWhere(
      (chapter) => chapter['id'] == audioChapterId,
    );
    if (index < 0) return;
    _navigateToChapter(chapters[index], targetVerseNumber: verseNumber);
  }

  List<String> _verseOrderFor(List<Map<String, dynamic>> verses) {
    if (identical(_verseOrderSource, verses)) return _cachedVerseOrder;
    _verseOrderSource = verses;
    _cachedVerseOrder = verses
        .map((verse) => verse['verse_key'] as String? ?? '')
        .where((key) => key.isNotEmpty)
        .toList(growable: false);
    return _cachedVerseOrder;
  }

  Future<void> _scrollToVerse(
    String verseKey, {
    bool resetCache = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;
    final key = _verseKeys[verseKey];
    if (key?.currentContext != null) {
      await Scrollable.ensureVisible(
        key!.currentContext!,
        duration: AppMotion.scroll,
        curve: AppMotion.emphasizedCurve,
        alignment: 0.15,
      );
      // Release the large cacheExtent now that initial navigation is done.
      if (resetCache && mounted && _listCacheExtent > 250.0) {
        setState(() => _listCacheExtent = 250.0);
      }
    }
  }

  void _showReciterSheet(BuildContext ctx) {
    unawaited(
      showModalBottomSheet<void>(
        context: ctx,
        sheetAnimationStyle: AppMotion.modalStyle,
        backgroundColor: const Color(0xFF1A2F1A),
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.6,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => const _ReciterSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chapterId = widget.chapter['id'] as int;
    ref.listen<AudioState>(audioProvider, (prev, next) {
      if (next.chapterId != null &&
          next.chapterId != chapterId &&
          prev?.chapterId == chapterId) {
        unawaited(_followAudioToChapter(next.chapterId!));
        return;
      }
      if (next.currentVerseKey != null &&
          next.chapterId == chapterId &&
          next.currentVerseKey != prev?.currentVerseKey) {
        unawaited(_scrollToVerse(next.currentVerseKey!));
      }
    });

    final lang = ref.watch(selectedQuranLanguageProvider);
    final fontSize = ref.watch(arabicFontSizeProvider);
    final translationFontSize = (fontSize * 15.0 / 24.0).clamp(10.0, 22.0);
    final versesAsync = ref.watch(surahVersesProvider(chapterId));
    final chaptersAsync = ref.watch(chaptersProvider);
    final isAudioActive = ref.watch(audioProvider.select((s) => s.isActive));

    // Scroll to target verse once the FutureProvider has resolved.
    // _hasScrolled prevents re-scrolling on subsequent rebuilds.
    if (!_hasScrolled &&
        versesAsync.hasValue &&
        _targetVerseNumber != null &&
        _targetVerseNumber! > 1) {
      _hasScrolled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(
          _scrollToVerse('$chapterId:$_targetVerseNumber', resetCache: true),
        );
      });
    }

    Map<String, dynamic>? prevChapter;
    Map<String, dynamic>? nextChapter;
    chaptersAsync.whenData((chapters) {
      final idx = chapters.indexWhere((c) => (c['id'] as int) == chapterId);
      if (idx > 0) prevChapter = chapters[idx - 1];
      if (idx >= 0 && idx < chapters.length - 1) {
        nextChapter = chapters[idx + 1];
      }
    });

    return GradientScaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Floated header (sober, no separate opaque band)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          widget.chapter['name_arabic'] as String? ?? '',
                          style: const TextStyle(
                            fontFamily: 'Lateef',
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                        Text(
                          widget.chapter['name_simple'] as String? ?? '',
                          style: GoogleFonts.poppins(
                            color: Colors.white60,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.mic_none_rounded,
                      color: Colors.white70,
                    ),
                    tooltip: AppLocalizations.of(context).reciter,
                    onPressed: () => _showReciterSheet(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  versesAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    error: (e, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.wifi_off,
                              color: Colors.white38,
                              size: 48,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              quranErrorMessage(
                                AppLocalizations.of(context),
                                e,
                                fallback: AppLocalizations.of(
                                  context,
                                ).connectionErrorRetry,
                              ),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: Colors.white54,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (verses) {
                      final verseOrder = _verseOrderFor(verses);
                      final extraItems = (_showBismillah ? 1 : 0) + 1;
                      return ListView.builder(
                        controller: _scrollController,
                        // ignore: deprecated_member_use
                        cacheExtent: _listCacheExtent,
                        padding: EdgeInsets.only(
                          bottom: isAudioActive ? 210 : 120,
                        ),
                        itemCount: verses.length + extraItems,
                        itemBuilder: (context, index) {
                          if (_showBismillah && index == 0) {
                            return _BismillahHeader(fontSize: fontSize);
                          }
                          final verseIndex = _showBismillah ? index - 1 : index;
                          if (verseIndex == verses.length) {
                            return _NavFooter(
                              prevChapter: prevChapter,
                              nextChapter: nextChapter,
                              onPrev: prevChapter != null
                                  ? () => _navigateToChapter(prevChapter!)
                                  : null,
                              onNext: nextChapter != null
                                  ? () => _navigateToChapter(nextChapter!)
                                  : null,
                            );
                          }
                          final verse = verses[verseIndex];
                          final verseNumber =
                              verse['verse_number'] as int? ?? (verseIndex + 1);
                          final verseKey =
                              verse['verse_key'] as String? ??
                              '$chapterId:$verseNumber';
                          final arabicText =
                              verse['text_uthmani'] as String? ?? '';
                          final translation = translationText(verse, lang);
                          final trText = translationText(verse, 'tr');

                          // Staggered entrance animation
                          final cappedIdx = verseIndex.clamp(0, 10);
                          final begin = cappedIdx * 0.07;
                          final end = (begin + 0.30).clamp(0.0, 1.0);
                          final anim = CurvedAnimation(
                            parent: _enterController,
                            curve: Interval(begin, end, curve: AppMotion.curve),
                          );
                          final itemKey = _verseKeys.putIfAbsent(
                            verseKey,
                            GlobalKey.new,
                          );

                          return FadeTransition(
                            key: itemKey,
                            opacity: anim,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(0, 0.08),
                                end: Offset.zero,
                              ).animate(anim),
                              child: _VerseItem(
                                surahId: chapterId,
                                surahName:
                                    widget.chapter['name_simple'] as String? ??
                                    '',
                                number: verseNumber,
                                verseKey: verseKey,
                                arabic: arabicText,
                                translation: translation,
                                trText: trText,
                                fontSize: fontSize,
                                translationFontSize: translationFontSize,
                                verseOrder: verseOrder,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  Positioned(
                    right: 16,
                    bottom: isAudioActive ? 170 : 40,
                    child: Column(
                      children: [
                        _FloatingFontBtn(
                          icon: Icons.add,
                          onTap: () => ref
                              .read(arabicFontSizeProvider.notifier)
                              .increase(),
                        ),
                        const SizedBox(height: 8),
                        _FloatingFontBtn(
                          icon: Icons.remove,
                          onTap: () => ref
                              .read(arabicFontSizeProvider.notifier)
                              .decrease(),
                        ),
                      ],
                    ),
                  ),
                  Consumer(
                    builder: (_, cRef, child) {
                      final audio = cRef.watch(audioProvider);
                      if (!audio.isActive) return const SizedBox.shrink();
                      return Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _MiniAudioBar(
                          audio: audio,
                          onOpenVerse: () => unawaited(_openAudioVerse(audio)),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Floating font size button ─────────────────────────────────────────────────

class _FloatingFontBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _FloatingFontBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withValues(alpha: 0.88),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(
              color: Colors.black38,
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

// ── Bismillah header ──────────────────────────────────────────────────────────

class _BismillahHeader extends StatelessWidget {
  final double fontSize;
  const _BismillahHeader({required this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.3)),
      ),
      child: RichText(
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        strutStyle: StrutStyle(
          fontFamily: 'ScheherazadeNew',
          fontSize: fontSize + 2,
          height: 2.0,
          forceStrutHeight: true,
        ),
        text: TextSpan(
          text: 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
          style: TextStyle(
            fontFamily: 'ScheherazadeNew',
            fontSize: fontSize + 2,
            color: AppTheme.lightGreen,
            height: 2.0,
          ),
        ),
      ),
    );
  }
}

// ── Navigation footer ─────────────────────────────────────────────────────────

class _NavFooter extends StatelessWidget {
  final Map<String, dynamic>? prevChapter;
  final Map<String, dynamic>? nextChapter;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  const _NavFooter({
    required this.prevChapter,
    required this.nextChapter,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
      child: Row(
        children: [
          if (onPrev != null)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPrev,
                icon: const Icon(Icons.chevron_left, size: 18),
                label: Text(
                  prevChapter!['name_simple'] as String? ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 12),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                ),
              ),
            )
          else
            const Expanded(child: SizedBox.shrink()),
          if (onPrev != null && onNext != null) const SizedBox(width: 12),
          if (onNext != null)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onNext,
                icon: Text(
                  nextChapter!['name_simple'] as String? ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 12),
                ),
                label: const Icon(Icons.chevron_right, size: 18),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white70,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                ),
              ),
            )
          else
            const Expanded(child: SizedBox.shrink()),
        ],
      ),
    );
  }
}

// ── Language selector ─────────────────────────────────────────────────────────

// ── Verse item ────────────────────────────────────────────────────────────────

class _VerseItem extends ConsumerWidget {
  final int surahId;
  final String surahName;
  final int number;
  final String verseKey;
  final String arabic;
  final String translation;
  final String trText;
  final double fontSize;
  final double translationFontSize;
  final List<String> verseOrder;

  const _VerseItem({
    required this.surahId,
    required this.surahName,
    required this.number,
    required this.verseKey,
    required this.arabic,
    required this.translation,
    required this.trText,
    required this.fontSize,
    required this.translationFontSize,
    required this.verseOrder,
  });

  void _showOptions(BuildContext context, WidgetRef ref) {
    final isFav = ref.read(favoritesProvider.notifier).isFavorite(verseKey);
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        sheetAnimationStyle: AppMotion.modalStyle,
        backgroundColor: const Color(0xFF1A2F1A),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (sheetCtx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Text(
                  '$surahName — $verseKey',
                  style: GoogleFonts.poppins(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.copy_outlined, color: Colors.white70),
                title: Text(
                  AppLocalizations.of(context).copyArabic,
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await Clipboard.setData(ClipboardData(text: arabic));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context).copied,
                          style: GoogleFonts.poppins(fontSize: 13),
                        ),
                        duration: const Duration(seconds: 1),
                        backgroundColor: AppTheme.primaryGreen,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.translate, color: Colors.white70),
                title: Text(
                  AppLocalizations.of(context).copyTranslation,
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await Clipboard.setData(ClipboardData(text: translation));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context).copied,
                          style: GoogleFonts.poppins(fontSize: 13),
                        ),
                        duration: const Duration(seconds: 1),
                        backgroundColor: AppTheme.primaryGreen,
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: Icon(
                  isFav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: isFav ? Colors.amber : Colors.white70,
                ),
                title: Text(
                  isFav
                      ? AppLocalizations.of(context).removeFromFavorites
                      : AppLocalizations.of(context).addToFavorites,
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  ref.read(favoritesProvider.notifier).toggle({
                    'surahId': surahId,
                    'surahName': surahName,
                    'verseNumber': number,
                    'verseKey': verseKey,
                    'arabic': arabic,
                    'trText': trText,
                  });
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(
      favoritesProvider.select(
        (favorites) => favorites.any((item) => item['verseKey'] == verseKey),
      ),
    );
    final isActive = ref.watch(
      audioProvider.select((s) => s.currentVerseKey == verseKey),
    );

    return GestureDetector(
      onLongPress: () => _showOptions(context, ref),
      child: AnimatedContainer(
        duration: AppMotion.standard,
        curve: AppMotion.curve,
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive
              ? AppTheme.primaryGreen.withValues(alpha: 0.13)
              : QuranColors.card(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive
                ? AppTheme.primaryGreen.withValues(alpha: 0.40)
                : QuranColors.border(context),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '$number',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppTheme.lightGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    _AudioBtn(
                      verseKey: verseKey,
                      surahId: surahId,
                      surahName: surahName,
                      verseOrder: verseOrder,
                    ),
                    if (isFav) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 18,
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            RichText(
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              strutStyle: StrutStyle(
                fontFamily: 'ScheherazadeNew',
                fontSize: fontSize,
                height: 2.0,
                forceStrutHeight: true,
              ),
              text: TextSpan(
                text: arabic,
                style: TextStyle(
                  fontFamily: 'ScheherazadeNew',
                  fontSize: fontSize,
                  color: Colors.white,
                  height: 2.0,
                ),
              ),
            ),
            if (translation.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(height: 1, color: QuranColors.divider(context)),
              const SizedBox(height: 10),
              Text(
                translation,
                style: GoogleFonts.poppins(
                  fontSize: translationFontSize,
                  color: Colors.white70,
                  height: 1.6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Audio play button (per verse) ─────────────────────────────────────────────

class _AudioBtn extends ConsumerWidget {
  final String verseKey;
  final int surahId;
  final String surahName;
  final List<String> verseOrder;

  const _AudioBtn({
    required this.verseKey,
    required this.surahId,
    required this.surahName,
    required this.verseOrder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playback = ref.watch(
      audioProvider.select((audio) {
        final isCurrent = audio.currentVerseKey == verseKey;
        return (
          isCurrent: isCurrent,
          isLoading: isCurrent && audio.isLoading,
          isPlaying: isCurrent && audio.isPlaying,
        );
      }),
    );
    final reciterId = ref.watch(selectedReciterProvider);
    final audioUrls = ref.watch(chapterAudioProvider((surahId, reciterId)));
    final isUrlsLoading = audioUrls.isLoading && !playback.isCurrent;

    return GestureDetector(
      onTap: () async {
        if (playback.isCurrent) {
          await ref.read(audioProvider.notifier).togglePause();
        } else {
          final urls = audioUrls.valueOrNull;
          if (urls != null) {
            await ref.read(fullSurahAudioProvider.notifier).stop();
            await ref
                .read(audioProvider.notifier)
                .playChapter(
                  startVerseKey: verseKey,
                  chapterId: surahId,
                  reciterId: reciterId,
                  surahName: surahName,
                  urls: urls,
                  verseOrder: verseOrder,
                );
          }
        }
      },
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: playback.isCurrent
              ? AppTheme.primaryGreen
              : AppTheme.primaryGreen.withValues(alpha: 0.18),
          shape: BoxShape.circle,
        ),
        child: (playback.isLoading || isUrlsLoading)
            ? const Padding(
                padding: EdgeInsets.all(7),
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: Colors.white,
                ),
              )
            : Icon(
                playback.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                size: 18,
                color: Colors.white,
              ),
      ),
    );
  }
}

// ── Mini audio bar (bottom of screen) ────────────────────────────────────────

class _MiniAudioBar extends ConsumerStatefulWidget {
  final AudioState audio;
  final VoidCallback onOpenVerse;

  const _MiniAudioBar({required this.audio, required this.onOpenVerse});

  @override
  ConsumerState<_MiniAudioBar> createState() => _MiniAudioBarState();
}

class _MiniAudioBarState extends ConsumerState<_MiniAudioBar> {
  double? _dragMilliseconds;

  @override
  Widget build(BuildContext context) {
    final audio = widget.audio;
    final l10n = AppLocalizations.of(context);
    final position =
        ref.watch(audioPositionProvider).valueOrNull ?? Duration.zero;
    final duration =
        ref.watch(audioDurationProvider).valueOrNull ?? Duration.zero;
    final durationMilliseconds = duration.inMilliseconds;
    final maxMilliseconds = durationMilliseconds > 0
        ? durationMilliseconds.toDouble()
        : 1.0;
    final currentMilliseconds =
        (_dragMilliseconds ?? position.inMilliseconds.toDouble()).clamp(
          0.0,
          maxMilliseconds,
        );
    final shownPosition = Duration(milliseconds: currentMilliseconds.round());
    final verseNumber =
        int.tryParse(audio.currentVerseKey?.split(':').last ?? '') ?? 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.darkGreen.withValues(alpha: 0.99),
            AppTheme.primaryGreen.withValues(alpha: 0.94),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: audio.isLoading
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.headphones_rounded,
                            color: AppTheme.lightGreen,
                            size: 22,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        audio.surahName.isEmpty ? 'Quran' : audio.surahName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        l10n.audioVerse(verseNumber),
                        style: GoogleFonts.poppins(
                          color: Colors.white60,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.openCurrentVerse,
                  icon: const Icon(
                    Icons.auto_stories_rounded,
                    color: AppTheme.lightGreen,
                    size: 24,
                  ),
                  onPressed: widget.onOpenVerse,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  icon: const Icon(
                    Icons.stop_rounded,
                    color: Colors.white60,
                    size: 24,
                  ),
                  onPressed: () => ref.read(audioProvider.notifier).stop(),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            SizedBox(
              height: 30,
              child: Row(
                children: [
                  SizedBox(
                    width: 36,
                    child: Text(
                      _formatAudioDuration(shownPosition),
                      style: GoogleFonts.poppins(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        activeTrackColor: AppTheme.lightGreen,
                        inactiveTrackColor: Colors.white24,
                        thumbColor: Colors.white,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 5,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 12,
                        ),
                      ),
                      child: Slider(
                        min: 0,
                        max: maxMilliseconds,
                        value: currentMilliseconds,
                        onChanged: durationMilliseconds <= 0
                            ? null
                            : (value) =>
                                  setState(() => _dragMilliseconds = value),
                        onChangeEnd: durationMilliseconds <= 0
                            ? null
                            : (value) {
                                setState(() => _dragMilliseconds = null);
                                unawaited(
                                  ref
                                      .read(audioProvider.notifier)
                                      .seek(
                                        Duration(milliseconds: value.round()),
                                      ),
                                );
                              },
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      _formatAudioDuration(duration),
                      textAlign: TextAlign.right,
                      style: GoogleFonts.poppins(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: l10n.previous,
                  icon: const Icon(
                    Icons.skip_previous_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                  onPressed: () =>
                      ref.read(audioProvider.notifier).playPrevious(),
                  visualDensity: VisualDensity.compact,
                ),
                const SizedBox(width: 12),
                Container(
                  width: 45,
                  height: 45,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      audio.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: AppTheme.darkGreen,
                      size: 30,
                    ),
                    onPressed: () =>
                        ref.read(audioProvider.notifier).togglePause(),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  tooltip: l10n.next,
                  icon: const Icon(
                    Icons.skip_next_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                  onPressed: () => ref.read(audioProvider.notifier).playNext(),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _formatAudioDuration(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
  }
  return '${twoDigits(minutes)}:${twoDigits(seconds)}';
}

// ── Reciter selection bottom sheet ────────────────────────────────────────────

class _ReciterSheet extends ConsumerWidget {
  const _ReciterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reciters = ref.watch(recitersProvider);
    final selected = ref.watch(selectedReciterProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 12, bottom: 4),
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Text(
            'Récitateur',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: reciters.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryGreen),
            ),
            error: (_, s) => Center(
              child: Text(
                AppLocalizations.of(context).loadingError,
                style: GoogleFonts.poppins(color: Colors.white54),
              ),
            ),
            data: (list) => ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final r = list[i];
                final id = r['id'] as int;
                final name = r['reciter_name'] as String? ?? '';
                final style = r['style'] as String? ?? '';
                final isSelected = id == selected;
                return ListTile(
                  title: Text(
                    name,
                    style: GoogleFonts.poppins(
                      color: isSelected ? AppTheme.lightGreen : Colors.white,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                  subtitle: style.isNotEmpty
                      ? Text(
                          style,
                          style: GoogleFonts.poppins(
                            color: Colors.white38,
                            fontSize: 12,
                          ),
                        )
                      : null,
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.lightGreen,
                        )
                      : null,
                  onTap: () {
                    unawaited(ref.read(audioProvider.notifier).stop());
                    ref.read(selectedReciterProvider.notifier).select(id);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ),
        SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
      ],
    );
  }
}
