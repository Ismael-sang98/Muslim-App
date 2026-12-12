import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/audio/full_surah_resume_data.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/blob_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/legacy_dark_theme.dart';
import '../../l10n/app_localizations.dart';
import 'full_surah_audio_provider.dart';
import 'verse_audio_provider.dart';
import 'quran_downloads_screen.dart';

class QuranAudioScreen extends ConsumerStatefulWidget {
  const QuranAudioScreen({super.key});

  @override
  ConsumerState<QuranAudioScreen> createState() => _QuranAudioScreenState();
}

class _QuranAudioScreenState extends ConsumerState<QuranAudioScreen> {
  static const _audioTileExtent = 70.0;

  final _searchController = TextEditingController();
  late final ScrollController _listController;
  String _query = '';
  bool _isResuming = false;

  @override
  void initState() {
    super.initState();
    final activeChapter = ref.read(fullSurahAudioProvider).chapterId;
    final savedChapter = ref.read(fullSurahResumeProvider)?.chapterId;
    final chapterId = activeChapter ?? savedChapter ?? 1;
    _listController = ScrollController(
      initialScrollOffset: (chapterId - 1) * _audioTileExtent,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _listController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recitersAsync = ref.watch(chapterRecitersProvider);
    final selectedReciterId = ref.watch(selectedChapterReciterProvider);
    final fullAudio = ref.watch(fullSurahAudioProvider);
    final resumeData = ref.watch(fullSurahResumeProvider);

    ref.listen(chapterRecitersProvider, (_, next) {
      next.whenData((reciters) {
        if (reciters.isEmpty) return;
        final selectedExists = reciters.any(
          (reciter) => reciter['id'] == selectedReciterId,
        );
        if (!selectedExists) {
          final firstId = (reciters.first['id'] as num).toInt();
          unawaited(
            ref.read(selectedChapterReciterProvider.notifier).select(firstId),
          );
        }
      });
    });

    final tracksAsync = selectedReciterId == null
        ? null
        : ref.watch(fullSurahTracksProvider(selectedReciterId));

    return LegacyScaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: BlobBackground()),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 14, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.quranAudio,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l10n.fullSurahRecitation,
                              style: GoogleFonts.poppins(
                                color: Colors.white54,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.manageDownloads,
                        icon: const Icon(
                          Icons.downloading,
                          color: AppTheme.lightGreen,
                          size: 28,
                        ),
                        onPressed:
                            selectedReciterId == null ||
                                tracksAsync?.valueOrNull == null
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => QuranDownloadsScreen(
                                    reciterId: selectedReciterId,
                                    reciterName: _selectedReciterName(
                                      recitersAsync.valueOrNull,
                                      selectedReciterId,
                                    ),
                                    tracks: tracksAsync!.valueOrNull!,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: recitersAsync.when(
                    loading: () => const SizedBox(
                      height: 54,
                      child: Center(
                        child: LinearProgressIndicator(
                          color: AppTheme.lightGreen,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                    ),
                    error: (_, _) => _RetryCard(
                      message: l10n.connectionError,
                      onRetry: () => ref.invalidate(chapterRecitersProvider),
                    ),
                    data: (reciters) => _ReciterSelector(
                      reciters: reciters,
                      selectedId: selectedReciterId,
                      onSelected: (id) async {
                        await ref.read(fullSurahAudioProvider.notifier).stop();
                        await ref
                            .read(selectedChapterReciterProvider.notifier)
                            .select(id);
                      },
                    ),
                  ),
                ),
                if (resumeData != null && !fullAudio.isActive)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: _ResumeListeningCard(
                      resumeData: resumeData,
                      isLoading: _isResuming,
                      onTap: () => _resumeLastListening(resumeData),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: GlassCard(
                    radius: 14,
                    blur: 14,
                    borderColor: Colors.white.withValues(alpha: 0.12),
                    padding: EdgeInsets.zero,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.quranSearchHint,
                        hintStyle: GoogleFonts.poppins(
                          color: Colors.white38,
                          fontSize: 12,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Colors.white38,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Colors.white38,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: recitersAsync.hasError
                      ? const SizedBox.shrink()
                      : tracksAsync == null
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.lightGreen,
                          ),
                        )
                      : tracksAsync.when(
                          loading: () => const Center(
                            child: CircularProgressIndicator(
                              color: AppTheme.lightGreen,
                            ),
                          ),
                          error: (_, _) => Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: _RetryCard(
                                message: l10n.connectionErrorCheckInternet,
                                onRetry: () => ref.invalidate(
                                  fullSurahTracksProvider(selectedReciterId!),
                                ),
                              ),
                            ),
                          ),
                          data: (tracks) {
                            final filtered = _filterTracks(tracks, _query);
                            final reciterName = _selectedReciterName(
                              recitersAsync.valueOrNull,
                              selectedReciterId!,
                            );
                            return ListView.builder(
                              controller: _listController,
                              itemExtent: _audioTileExtent,
                              padding: EdgeInsets.only(
                                bottom: fullAudio.isActive ? 190 : 110,
                              ),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) => _AudioSurahTile(
                                track: filtered[index],
                                audio: fullAudio,
                                reciterId: selectedReciterId,
                                onTap: () => _playTrack(
                                  filtered[index],
                                  tracks,
                                  selectedReciterId,
                                  reciterName,
                                ),
                                onDownload: () => _downloadTrack(
                                  filtered[index],
                                  selectedReciterId,
                                ),
                                onDelete: () => _deleteDownload(
                                  filtered[index],
                                  selectedReciterId,
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          if (fullAudio.isActive)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _FullSurahPlayer(audio: fullAudio),
            ),
        ],
      ),
    );
  }

  Future<void> _resumeLastListening(FullSurahResumeData resumeData) async {
    if (_isResuming) return;
    setState(() => _isResuming = true);
    try {
      if (ref.read(selectedChapterReciterProvider) != resumeData.reciterId) {
        await ref
            .read(selectedChapterReciterProvider.notifier)
            .select(resumeData.reciterId);
      }
      final tracks = await ref.read(
        fullSurahTracksProvider(resumeData.reciterId).future,
      );
      final track = tracks.cast<FullSurahTrack?>().firstWhere(
        (item) => item?.chapterId == resumeData.chapterId,
        orElse: () => null,
      );
      if (track == null) throw StateError('Saved surah is unavailable');

      final reciters = ref.read(chapterRecitersProvider).valueOrNull;
      final currentReciterName = _selectedReciterName(
        reciters,
        resumeData.reciterId,
      );
      final reciterName = currentReciterName.isEmpty
          ? resumeData.reciterName
          : currentReciterName;
      _searchController.clear();
      if (mounted) setState(() => _query = '');
      await ref.read(audioProvider.notifier).stop();
      await ref
          .read(fullSurahAudioProvider.notifier)
          .playTrack(
            track: track,
            tracks: tracks,
            reciterId: resumeData.reciterId,
            reciterName: reciterName,
            initialPosition: resumeData.position,
          );
      _scrollToChapter(resumeData.chapterId);
    } catch (_) {
      if (mounted) {
        _showMessage(AppLocalizations.of(context).connectionErrorCheckInternet);
      }
    } finally {
      if (mounted) setState(() => _isResuming = false);
    }
  }

  void _scrollToChapter(int chapterId) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_listController.hasClients) return;
      final target = ((chapterId - 1) * _audioTileExtent).clamp(
        0.0,
        _listController.position.maxScrollExtent,
      );
      unawaited(
        _listController.animateTo(
          target,
          duration: AppMotion.scroll,
          curve: AppMotion.curve,
        ),
      );
    });
  }

  Future<void> _playTrack(
    FullSurahTrack track,
    List<FullSurahTrack> tracks,
    int reciterId,
    String reciterName,
  ) async {
    final current = ref.read(fullSurahAudioProvider);
    if (current.chapterId == track.chapterId) {
      await ref.read(fullSurahAudioProvider.notifier).togglePause();
      return;
    }
    await ref.read(audioProvider.notifier).stop();
    await ref
        .read(fullSurahAudioProvider.notifier)
        .playTrack(
          track: track,
          tracks: tracks,
          reciterId: reciterId,
          reciterName: reciterName,
        );
  }

  Future<void> _downloadTrack(FullSurahTrack track, int reciterId) async {
    final l10n = AppLocalizations.of(context);
    final key = FullSurahDownloadKey(
      reciterId: reciterId,
      chapterId: track.chapterId,
    );
    final outcome = await ref
        .read(fullSurahDownloadProvider.notifier)
        .download(key: key, track: track);
    if (outcome == SurahDownloadOutcome.downloaded) {
      ref.invalidate(downloadedSurahPathProvider(key));
      ref.invalidate(downloadedSurahsProvider(reciterId));
    }
    if (!mounted) return;
    if (outcome == SurahDownloadOutcome.downloaded) {
      _showMessage(l10n.downloadComplete(track.name));
    } else if (outcome == SurahDownloadOutcome.failed) {
      _showMessage(l10n.downloadFailed);
    }
  }

  Future<void> _deleteDownload(FullSurahTrack track, int reciterId) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: AppMotion.modalStyle,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF153624),
        title: Text(
          l10n.deleteDownloadedSurahTitle,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 18),
        ),
        content: Text(
          l10n.deleteDownloadedSurahMessage(track.name),
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.delete,
              style: const TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final key = FullSurahDownloadKey(
      reciterId: reciterId,
      chapterId: track.chapterId,
    );
    final current = ref.read(fullSurahAudioProvider);
    if (current.chapterId == track.chapterId &&
        current.reciterId == reciterId) {
      await ref.read(fullSurahAudioProvider.notifier).stop();
    }
    await ref.read(fullSurahDownloadProvider.notifier).delete(key);
    ref.invalidate(downloadedSurahPathProvider(key));
    ref.invalidate(downloadedSurahsProvider(reciterId));
    if (mounted) _showMessage(l10n.downloadDeleted);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ResumeListeningCard extends StatelessWidget {
  final FullSurahResumeData resumeData;
  final bool isLoading;
  final VoidCallback onTap;

  const _ResumeListeningCard({
    required this.resumeData,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final duration = resumeData.duration;
    final progress = duration > Duration.zero
        ? (resumeData.positionMilliseconds / resumeData.durationMilliseconds)
              .clamp(0.0, 1.0)
        : 0.0;
    return GlassCard(
      radius: 16,
      blur: 16,
      borderColor: AppTheme.lightGreen.withValues(alpha: 0.35),
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isLoading ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 12, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.28),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.history_rounded,
                      color: AppTheme.lightGreen,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context).resumeListening,
                          style: GoogleFonts.poppins(
                            color: AppTheme.lightGreen,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${resumeData.chapterId}. ${resumeData.surahName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (resumeData.reciterName.isNotEmpty)
                          Text(
                            resumeData.reciterName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (isLoading)
                    const SizedBox(
                      width: 30,
                      height: 30,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppTheme.lightGreen,
                      ),
                    )
                  else
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppTheme.lightGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: AppTheme.darkGreen,
                        size: 25,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    _formatDuration(resumeData.position),
                    style: GoogleFonts.poppins(
                      color: Colors.white54,
                      fontSize: 9,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        color: AppTheme.lightGreen,
                        backgroundColor: Colors.white12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    duration > Duration.zero
                        ? _formatDuration(duration)
                        : '--:--',
                    style: GoogleFonts.poppins(
                      color: Colors.white54,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReciterSelector extends StatelessWidget {
  final List<Map<String, dynamic>> reciters;
  final int? selectedId;
  final ValueChanged<int> onSelected;

  const _ReciterSelector({
    required this.reciters,
    required this.selectedId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final validSelectedId = reciters.any((item) => item['id'] == selectedId)
        ? selectedId
        : null;
    return GlassCard(
      radius: 14,
      blur: 16,
      borderColor: AppTheme.primaryGreen.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: validSelectedId,
          hint: Text(
            AppLocalizations.of(context).reciter,
            style: GoogleFonts.poppins(color: Colors.white54, fontSize: 15),
          ),
          isExpanded: true,
          dropdownColor: const Color(0xFF153624),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppTheme.lightGreen,
          ),
          items: reciters.map((reciter) {
            final id = (reciter['id'] as num).toInt();
            return DropdownMenuItem<int>(
              value: id,
              child: Text(
                chapterReciterName(reciter),
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) onSelected(value);
          },
        ),
      ),
    );
  }
}

class _AudioSurahTile extends ConsumerWidget {
  final FullSurahTrack track;
  final FullSurahAudioState audio;
  final int reciterId;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  const _AudioSurahTile({
    required this.track,
    required this.audio,
    required this.reciterId,
    required this.onTap,
    required this.onDownload,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = FullSurahDownloadKey(
      reciterId: reciterId,
      chapterId: track.chapterId,
    );
    final localPath = ref.watch(downloadedSurahPathProvider(key)).valueOrNull;
    final download = ref.watch(
      fullSurahDownloadProvider.select((downloads) => downloads[key]),
    );
    final isDownloaded = localPath != null;
    final canPlay = track.isAvailable || isDownloaded;
    final isCurrent = audio.chapterId == track.chapterId;
    return InkWell(
      onTap: canPlay ? onTap : null,
      child: AnimatedContainer(
        duration: AppMotion.standard,
        curve: AppMotion.curve,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: isCurrent
              ? AppTheme.primaryGreen.withValues(alpha: 0.16)
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.4),
                ),
              ),
              child: Center(
                child: Text(
                  '${track.chapterId}',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    color: AppTheme.lightGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.name,
                    style: GoogleFonts.poppins(
                      color: canPlay ? Colors.white : Colors.white38,
                      fontSize: 15,
                      fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  Text(
                    download?.phase == SurahDownloadPhase.downloading
                        ? AppLocalizations.of(
                            context,
                          ).downloadProgress((download!.progress * 100).round())
                        : isDownloaded
                        ? '${AppLocalizations.of(context).availableOffline} · ${_formatFileSize(track.fileSize)}'
                        : track.isAvailable
                        ? _formatFileSize(track.fileSize)
                        : AppLocalizations.of(context).audioUnavailable,
                    style: GoogleFonts.poppins(
                      color: isDownloaded || isCurrent
                          ? AppTheme.lightGreen
                          : Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              track.arabicName,
              style: const TextStyle(
                fontFamily: 'Lateef',
                color: Colors.white,
                fontSize: 25,
              ),
            ),
            const SizedBox(width: 4),
            _DownloadAction(
              track: track,
              download: download,
              isDownloaded: isDownloaded,
              onDownload: onDownload,
              onDelete: onDelete,
              onCancel: () =>
                  ref.read(fullSurahDownloadProvider.notifier).cancel(key),
            ),
            const SizedBox(width: 2),
            if (isCurrent && audio.isLoading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.lightGreen,
                ),
              )
            else
              Icon(
                !canPlay
                    ? Icons.cloud_off_rounded
                    : isCurrent && audio.isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded,
                color: canPlay ? AppTheme.lightGreen : Colors.white24,
                size: 28,
              ),
          ],
        ),
      ),
    );
  }
}

class _DownloadAction extends StatelessWidget {
  final FullSurahTrack track;
  final SurahDownloadProgress? download;
  final bool isDownloaded;
  final VoidCallback onDownload;
  final VoidCallback onDelete;
  final VoidCallback onCancel;

  const _DownloadAction({
    required this.track,
    required this.download,
    required this.isDownloaded,
    required this.onDownload,
    required this.onDelete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (download?.phase == SurahDownloadPhase.downloading) {
      return Tooltip(
        message: l10n.cancelDownload,
        child: InkResponse(
          onTap: onCancel,
          radius: 22,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: download!.progress > 0 ? download!.progress : null,
                  strokeWidth: 2.5,
                  color: AppTheme.lightGreen,
                  backgroundColor: Colors.white12,
                ),
                const Icon(
                  Icons.close_rounded,
                  color: Colors.white70,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (isDownloaded) {
      return IconButton(
        tooltip: l10n.deleteDownload,
        icon: const Icon(
          Icons.download_done_rounded,
          color: AppTheme.lightGreen,
          size: 22,
        ),
        onPressed: onDelete,
      );
    }

    if (!track.isAvailable) return const SizedBox(width: 40);
    return IconButton(
      tooltip: l10n.downloadForOffline,
      icon: Icon(
        download?.phase == SurahDownloadPhase.failed
            ? Icons.cloud_download_outlined
            : Icons.download_for_offline_outlined,
        color: download?.phase == SurahDownloadPhase.failed
            ? Colors.redAccent
            : Colors.white54,
        size: 22,
      ),
      onPressed: onDownload,
    );
  }
}

class _FullSurahPlayer extends ConsumerStatefulWidget {
  final FullSurahAudioState audio;

  const _FullSurahPlayer({required this.audio});

  @override
  ConsumerState<_FullSurahPlayer> createState() => _FullSurahPlayerState();
}

class _FullSurahPlayerState extends ConsumerState<_FullSurahPlayer> {
  double? _dragMilliseconds;

  @override
  Widget build(BuildContext context) {
    final audio = widget.audio;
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

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.darkGreen.withValues(alpha: 0.99),
            AppTheme.primaryGreen.withValues(alpha: 0.95),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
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
                const Icon(
                  Icons.album_rounded,
                  color: AppTheme.lightGreen,
                  size: 35,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        audio.surahName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        audio.reciterName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: Colors.white54,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.stop_rounded,
                    color: Colors.white60,
                    size: 30,
                  ),
                  onPressed: () =>
                      ref.read(fullSurahAudioProvider.notifier).stop(),
                ),
              ],
            ),
            Row(
              children: [
                Text(
                  _formatDuration(
                    Duration(milliseconds: currentMilliseconds.round()),
                  ),
                  style: GoogleFonts.poppins(
                    color: Colors.white60,
                    fontSize: 11,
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
                                    .read(fullSurahAudioProvider.notifier)
                                    .seek(
                                      Duration(milliseconds: value.round()),
                                    ),
                              );
                            },
                    ),
                  ),
                ),
                Text(
                  _formatDuration(duration),
                  style: GoogleFonts.poppins(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.skip_previous_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                  onPressed: () =>
                      ref.read(fullSurahAudioProvider.notifier).playPrevious(),
                ),
                Container(
                  width: 50,
                  height: 50,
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
                        ref.read(fullSurahAudioProvider.notifier).togglePause(),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.skip_next_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                  onPressed: () =>
                      ref.read(fullSurahAudioProvider.notifier).playNext(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RetryCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RetryCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 14,
      blur: 14,
      borderColor: Colors.white12,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_rounded, color: Colors.white38),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.poppins(color: Colors.white60, fontSize: 12),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppTheme.lightGreen),
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

List<FullSurahTrack> _filterTracks(List<FullSurahTrack> tracks, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return tracks;
  final number = int.tryParse(normalized);
  return tracks.where((track) {
    return track.name.toLowerCase().contains(normalized) ||
        track.arabicName.contains(query.trim()) ||
        track.chapterId == number;
  }).toList();
}

String _selectedReciterName(
  List<Map<String, dynamic>>? reciters,
  int selectedId,
) {
  if (reciters == null) return '';
  for (final reciter in reciters) {
    if (reciter['id'] == selectedId) return chapterReciterName(reciter);
  }
  return '';
}

String _formatFileSize(int bytes) {
  if (bytes <= 0) return 'MP3';
  final megabytes = bytes / (1024 * 1024);
  return '${megabytes.toStringAsFixed(megabytes >= 10 ? 0 : 1)} MB';
}

String _formatDuration(Duration duration) {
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
