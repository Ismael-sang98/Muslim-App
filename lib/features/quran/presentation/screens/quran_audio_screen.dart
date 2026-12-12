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
import '../../application/full_surah_audio_notifier.dart';
import '../../application/quran_audio_providers.dart';
import '../../domain/audio_catalog.dart';
import '../../domain/audio_rules.dart';
import '../../domain/full_surah_bookmark.dart';
import '../../full_surah_download_provider.dart';
import '../../quran_downloads_screen.dart';
import '../widgets/audio_screen_header.dart';
import '../widgets/delete_download_dialog.dart';
import '../widgets/full_surah_player_bar.dart';
import '../widgets/player_slide_in.dart';
import '../widgets/surah_audio_list.dart';

/// Full-surah listening (docs/05 §3 QuranAudio, PRD M10.2): reciter,
/// « resume listening », surah search, the 114 surahs and the player.
class QuranAudioScreen extends ConsumerStatefulWidget {
  const QuranAudioScreen({super.key});

  @override
  ConsumerState<QuranAudioScreen> createState() => _QuranAudioScreenState();
}

class _QuranAudioScreenState extends ConsumerState<QuranAudioScreen> {
  final TextEditingController _search = TextEditingController();
  late final ScrollController _list;
  String _query = '';
  bool _resuming = false;

  /// Room left under the list for the player.
  static const double _playerClearance =
      AppSpacing.space96 * 2 + AppSpacing.space16;

  @override
  void initState() {
    super.initState();
    final chapterId =
        ref.read(fullSurahAudioProvider).chapterId ??
        ref.read(fullSurahBookmarkProvider)?.chapterId ??
        1;
    _list = ScrollController(
      initialScrollOffset: (chapterId - 1) * SurahAudioList.itemExtent,
    );
    // Falls back to the first reciter when none (or a vanished one) is saved.
    ref.listenManual(chapterRecitersProvider, (_, next) {
      final reciters = next.valueOrNull;
      if (reciters == null) return;
      unawaited(ref.read(chapterReciterProvider.notifier).adopt(reciters));
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _search.dispose();
    _list.dispose();
    super.dispose();
  }

  String _reciterName(int reciterId) {
    final reciters = ref.read(chapterRecitersProvider).valueOrNull ?? [];
    for (final reciter in reciters) {
      if (reciter.id == reciterId) return reciter.name;
    }
    return '';
  }

  void _clearSearch() {
    _search.clear();
    setState(() => _query = '');
  }

  Future<void> _play(FullSurahTrack track, List<FullSurahTrack> tracks) async {
    final reciterId = ref.read(chapterReciterProvider);
    if (reciterId == null) return;
    final notifier = ref.read(fullSurahAudioProvider.notifier);
    if (ref.read(fullSurahAudioProvider).chapterId == track.chapterId) {
      await notifier.togglePause();
      return;
    }
    await notifier.playTrack(
      track: track,
      tracks: tracks,
      reciterId: reciterId,
      reciterName: _reciterName(reciterId),
    );
  }

  Future<void> _resume(FullSurahResumeBookmark bookmark) async {
    if (_resuming) return;
    setState(() => _resuming = true);
    try {
      final reciters = ref.read(chapterReciterProvider.notifier);
      if (ref.read(chapterReciterProvider) != bookmark.reciterId) {
        await reciters.select(bookmark.reciterId);
      }
      final tracks = await ref.read(
        fullSurahTracksProvider(bookmark.reciterId).future,
      );
      final track = tracks.firstWhere((t) => t.chapterId == bookmark.chapterId);
      final name = _reciterName(bookmark.reciterId);
      _clearSearch();
      await ref
          .read(fullSurahAudioProvider.notifier)
          .playTrack(
            track: track,
            tracks: tracks,
            reciterId: bookmark.reciterId,
            reciterName: name.isEmpty ? bookmark.reciterName : name,
            initialPosition: bookmark.position,
          );
      _scrollTo(bookmark.chapterId);
    } catch (_) {
      if (mounted) {
        _snack(AppLocalizations.of(context).connectionErrorCheckInternet);
      }
    } finally {
      if (mounted) setState(() => _resuming = false);
    }
  }

  Future<void> _delete(FullSurahTrack track) async {
    final reciterId = ref.read(chapterReciterProvider);
    if (reciterId == null) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDeleteDownload(context, track.name);
    if (!confirmed || !mounted) return;
    final audio = ref.read(fullSurahAudioProvider);
    if (audio.chapterId == track.chapterId && audio.reciterId == reciterId) {
      await ref.read(fullSurahAudioProvider.notifier).stop();
    }
    final key = FullSurahDownloadKey(
      reciterId: reciterId,
      chapterId: track.chapterId,
    );
    await ref.read(fullSurahDownloadProvider.notifier).delete(key);
    ref
      ..invalidate(downloadedSurahPathProvider(key))
      ..invalidate(downloadedSurahsProvider(reciterId));
    _snack(l10n.downloadDeleted);
  }

  void _scrollTo(int chapterId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_list.hasClients) return;
      final target = ((chapterId - 1) * SurahAudioList.itemExtent).clamp(
        0.0,
        _list.position.maxScrollExtent,
      );
      unawaited(
        _list.animateTo(
          target,
          duration: AppMotion.of(context, AppMotion.scroll),
          curve: AppMotion.curve,
        ),
      );
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openDownloads(int reciterId, List<FullSurahTrack> tracks) => unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuranDownloadsScreen(
          reciterId: reciterId,
          reciterName: _reciterName(reciterId),
          tracks: tracks,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final reciterId = ref.watch(chapterReciterProvider);
    final tracks = ref.watch(selectedReciterTracksProvider);
    final audio = ref.watch(fullSurahAudioProvider);
    final bookmark = ref.watch(fullSurahBookmarkProvider);
    final loaded = tracks?.valueOrNull;
    return AppScaffold(
      body: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          final palette = AppPalette.of(context);
          return Column(
            children: [
              AppTopBar.page(
                title: l10n.quranAudio,
                subtitle: l10n.fullSurahRecitation,
                actions: [
                  IconButton(
                    tooltip: l10n.manageDownloads,
                    icon: Icon(
                      Icons.download_for_offline_outlined,
                      color: palette.textPrimary,
                    ),
                    onPressed: reciterId == null || loaded == null
                        ? null
                        : () => _openDownloads(reciterId, loaded),
                  ),
                ],
              ),
              AudioScreenHeader(
                bookmark: audio.isActive ? null : bookmark,
                resuming: _resuming,
                onResume: (saved) => unawaited(_resume(saved)),
                search: _search,
                onSearchChanged: (value) => setState(() => _query = value),
                onSearchCleared: _clearSearch,
              ),
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(child: _tracks(tracks, audio)),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: PlayerSlideIn(
                        player: audio.isActive
                            ? FullSurahPlayerBar(
                                onShowSurah: () =>
                                    _scrollTo(audio.chapterId ?? 1),
                              )
                            : null,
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

  Widget _tracks(
    AsyncValue<List<FullSurahTrack>>? tracks,
    FullSurahAudioState audio,
  ) {
    final reciterId = ref.watch(chapterReciterProvider);
    if (tracks == null || reciterId == null) return SurahAudioList.skeleton();
    final downloaded = ref
        .watch(downloadedSurahsProvider(reciterId))
        .valueOrNull
        ?.keys
        .toSet();
    final offline = ref.watch(audioOfflineProvider);
    return tracks.when(
      loading: () => SurahAudioList.skeleton(),
      error: (error, _) => ErrorState(
        error: error,
        onRetry: () => ref.invalidate(fullSurahTracksProvider(reciterId)),
      ),
      data: (all) => SurahAudioList(
        tracks: filterTracks(all, _query),
        downloaded: downloaded ?? const {},
        offline: offline,
        controller: _list,
        bottomPadding: audio.isActive ? _playerClearance : AppSpacing.space32,
        playbackOf: (chapterId) {
          final current = audio.chapterId == chapterId;
          return (
            current: current,
            loading: current && audio.isLoading,
            playing: current && audio.isPlaying,
          );
        },
        onPlay: (track) => unawaited(_play(track, all)),
        onDelete: (track) => unawaited(_delete(track)),
      ),
    );
  }
}
