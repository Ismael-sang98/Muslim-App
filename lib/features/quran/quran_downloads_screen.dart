import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/blob_background.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/legacy_dark_theme.dart';
import '../../l10n/app_localizations.dart';
import 'application/full_surah_audio_notifier.dart';
import 'data/local_surah_audio.dart';
import 'domain/audio_catalog.dart';
import 'full_surah_download_provider.dart';

enum _DownloadFilter { all, downloaded, notDownloaded }

class QuranDownloadsScreen extends ConsumerStatefulWidget {
  final int reciterId;
  final String reciterName;
  final List<FullSurahTrack> tracks;

  const QuranDownloadsScreen({
    super.key,
    required this.reciterId,
    required this.reciterName,
    required this.tracks,
  });

  @override
  ConsumerState<QuranDownloadsScreen> createState() =>
      _QuranDownloadsScreenState();
}

class _QuranDownloadsScreenState extends ConsumerState<QuranDownloadsScreen> {
  final Set<int> _selected = {};
  _DownloadFilter _filter = _DownloadFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final downloadedAsync = ref.watch(
      downloadedSurahsProvider(widget.reciterId),
    );
    final downloaded = downloadedAsync.valueOrNull ?? const <int, int>{};
    final batch = ref.watch(fullSurahBatchDownloadProvider);
    final visibleTracks = widget.tracks.where((track) {
      return switch (_filter) {
        _DownloadFilter.all => true,
        _DownloadFilter.downloaded => downloaded.containsKey(track.chapterId),
        _DownloadFilter.notDownloaded => !downloaded.containsKey(
          track.chapterId,
        ),
      };
    }).toList();
    final storageBytes = downloaded.values.fold<int>(
      0,
      (sum, size) => sum + size,
    );

    return LegacyScaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: BlobBackground()),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _Header(reciterName: widget.reciterName),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                  child: _StorageSummary(
                    downloadedCount: downloaded.length,
                    storageBytes: storageBytes,
                    isLoading: downloadedAsync.isLoading,
                    canDeleteAll: downloaded.isNotEmpty && !batch.hasQueue,
                    onDeleteAll: _deleteAll,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: GlassCard(
                    radius: 14,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(
                        l10n.wifiOnlyDownloads,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        l10n.wifiOnlyDownloadsDescription,
                        style: GoogleFonts.poppins(
                          color: Colors.white38,
                          fontSize: 10,
                        ),
                      ),
                      activeTrackColor: AppTheme.primaryGreen,
                      activeThumbColor: AppTheme.darkGreen,
                      value: batch.wifiOnly,
                      onChanged: batch.hasQueue
                          ? null
                          : (value) => ref
                                .read(fullSurahBatchDownloadProvider.notifier)
                                .setWifiOnly(value),
                    ),
                  ),
                ),
                _Filters(
                  filter: _filter,
                  onChanged: (filter) => setState(() => _filter = filter),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 10, 4),
                  child: Row(
                    children: [
                      TextButton.icon(
                        onPressed: batch.hasQueue || downloadedAsync.isLoading
                            ? null
                            : () => _selectVisible(visibleTracks, downloaded),
                        icon: const Icon(
                          Icons.library_add_check_rounded,
                          size: 18,
                        ),
                        label: Text(l10n.selectAll),
                      ),
                      IconButton(
                        tooltip: l10n.deselectAll,
                        onPressed: _selected.isEmpty
                            ? null
                            : () => setState(_selected.clear),
                        icon: const Icon(Icons.deselect_rounded),
                      ),
                      const Spacer(),
                      Text(
                        '${_selected.length} / ${widget.tracks.length}',
                        style: GoogleFonts.poppins(
                          color: _selected.isEmpty
                              ? Colors.white38
                              : AppTheme.lightGreen,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: downloadedAsync.hasError
                      ? Center(
                          child: Text(
                            l10n.loadingError,
                            style: GoogleFonts.poppins(color: Colors.white60),
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.only(
                            bottom:
                                batch.hasQueue ||
                                    batch.isComplete ||
                                    _selected.isNotEmpty
                                ? 150
                                : 28,
                          ),
                          itemCount: visibleTracks.length,
                          itemBuilder: (context, index) {
                            final track = visibleTracks[index];
                            final isDownloaded = downloaded.containsKey(
                              track.chapterId,
                            );
                            final isSelected = _selected.contains(
                              track.chapterId,
                            );
                            final isCurrent =
                                batch.current?.key.reciterId ==
                                    widget.reciterId &&
                                batch.current?.track.chapterId ==
                                    track.chapterId;
                            return _DownloadTrackTile(
                              track: track,
                              isDownloaded: isDownloaded,
                              isSelected: isSelected,
                              isCurrent: isCurrent,
                              enabled: !batch.hasQueue,
                              onSelected: isDownloaded || !track.isAvailable
                                  ? null
                                  : () => _toggle(track.chapterId),
                              onDelete: isDownloaded
                                  ? () => _deleteTrack(track)
                                  : null,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          if (batch.hasQueue || batch.isComplete)
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: _BatchPanel(batch: batch, onResume: _resumeBatch),
            )
          else if (_selected.isNotEmpty)
            Positioned(
              left: 10,
              right: 10,
              bottom: 8,
              child: _SelectionPanel(
                count: _selected.length,
                bytes: _selectedTracks.fold<int>(
                  0,
                  (sum, track) => sum + track.fileSize,
                ),
                onStart: _startBatch,
              ),
            ),
        ],
      ),
    );
  }

  List<FullSurahTrack> get _selectedTracks => widget.tracks
      .where((track) => _selected.contains(track.chapterId))
      .toList();

  void _selectVisible(List<FullSurahTrack> visible, Map<int, int> downloaded) {
    setState(() {
      _selected.addAll(
        visible
            .where(
              (track) =>
                  track.isAvailable && !downloaded.containsKey(track.chapterId),
            )
            .map((track) => track.chapterId),
      );
    });
  }

  void _toggle(int chapterId) {
    setState(() {
      _selected.contains(chapterId)
          ? _selected.remove(chapterId)
          : _selected.add(chapterId);
    });
  }

  Future<void> _startBatch() async {
    final l10n = AppLocalizations.of(context);
    final tracks = _selectedTracks;
    final bytes = tracks.fold<int>(0, (sum, track) => sum + track.fileSize);
    final confirmed = await showDialog<bool>(
      context: context,
      animationStyle: AppMotion.modalStyle,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF153624),
        title: Text(
          l10n.confirmBatchDownloadTitle,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 18),
        ),
        content: Text(
          l10n.confirmBatchDownloadMessage(tracks.length, _formatBytes(bytes)),
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.startDownload),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final outcome = await ref
        .read(fullSurahBatchDownloadProvider.notifier)
        .start(reciterId: widget.reciterId, tracks: tracks);
    if (!mounted) return;
    if (outcome == BatchDownloadStartOutcome.noWifi) {
      _showMessage(l10n.wifiRequiredForDownloads);
    } else if (outcome == BatchDownloadStartOutcome.insufficientStorage) {
      final batch = ref.read(fullSurahBatchDownloadProvider);
      _showMessage(
        l10n.insufficientStorageForDownloads(
          _formatBytes(batch.requiredBytes),
          _formatBytes(batch.availableBytes),
        ),
      );
    } else if (outcome == BatchDownloadStartOutcome.started) {
      setState(_selected.clear);
    }
  }

  Future<void> _resumeBatch() async {
    final outcome = await ref
        .read(fullSurahBatchDownloadProvider.notifier)
        .resume();
    if (mounted && outcome == BatchDownloadStartOutcome.noWifi) {
      _showMessage(AppLocalizations.of(context).wifiRequiredForDownloads);
    }
  }

  Future<void> _deleteTrack(FullSurahTrack track) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirmDelete(
      title: l10n.deleteDownloadedSurahTitle,
      message: l10n.deleteDownloadedSurahMessage(track.name),
    );
    if (confirmed != true || !mounted) return;

    final audio = ref.read(fullSurahAudioProvider);
    if (audio.reciterId == widget.reciterId &&
        audio.chapterId == track.chapterId) {
      await ref.read(fullSurahAudioProvider.notifier).stop();
    }
    final key = FullSurahDownloadKey(
      reciterId: widget.reciterId,
      chapterId: track.chapterId,
    );
    await ref.read(fullSurahDownloadProvider.notifier).delete(key);
    ref.invalidate(downloadedSurahPathProvider(key));
    ref.invalidate(downloadedSurahsProvider(widget.reciterId));
    if (mounted) _showMessage(l10n.downloadDeleted);
  }

  Future<void> _deleteAll() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await _confirmDelete(
      title: l10n.deleteAllDownloads,
      message: l10n.confirmDeleteAllDownloads,
    );
    if (confirmed != true || !mounted) return;

    final audio = ref.read(fullSurahAudioProvider);
    if (audio.reciterId == widget.reciterId) {
      await ref.read(fullSurahAudioProvider.notifier).stop();
    }
    final service = ref.read(fullSurahDownloadServiceProvider);
    await service.deleteAll(reciterId: widget.reciterId);
    for (final track in widget.tracks) {
      ref.invalidate(
        downloadedSurahPathProvider(
          FullSurahDownloadKey(
            reciterId: widget.reciterId,
            chapterId: track.chapterId,
          ),
        ),
      );
    }
    ref.invalidate(downloadedSurahsProvider(widget.reciterId));
    if (mounted) _showMessage(l10n.allDownloadsDeleted);
  }

  Future<bool?> _confirmDelete({
    required String title,
    required String message,
  }) {
    final l10n = AppLocalizations.of(context);
    return showDialog<bool>(
      context: context,
      animationStyle: AppMotion.modalStyle,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF153624),
        title: Text(
          title,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 18),
        ),
        content: Text(
          message,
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
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Header extends StatelessWidget {
  final String reciterName;

  const _Header({required this.reciterName});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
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
                  l10n.quranDownloads,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  reciterName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white54,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageSummary extends StatelessWidget {
  final int downloadedCount;
  final int storageBytes;
  final bool isLoading;
  final bool canDeleteAll;
  final VoidCallback onDeleteAll;

  const _StorageSummary({
    required this.downloadedCount,
    required this.storageBytes,
    required this.isLoading,
    required this.canDeleteAll,
    required this.onDeleteAll,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      radius: 16,
      borderColor: AppTheme.primaryGreen.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          const Icon(Icons.sd_storage_rounded, color: AppTheme.lightGreen),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLoading
                      ? l10n.loading
                      : l10n.downloadedSurahsCount(downloadedCount),
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  l10n.storageUsed(_formatBytes(storageBytes)),
                  style: GoogleFonts.poppins(
                    color: Colors.white38,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.deleteAllDownloads,
            onPressed: canDeleteAll ? onDeleteAll : null,
            icon: const Icon(Icons.delete_sweep_outlined),
            color: Colors.red[200],
            disabledColor: Colors.white24,
          ),
        ],
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  final _DownloadFilter filter;
  final ValueChanged<_DownloadFilter> onChanged;

  const _Filters({required this.filter, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
      child: Row(
        children: [
          _FilterChip(
            label: l10n.allSurahs,
            selected: filter == _DownloadFilter.all,
            onTap: () => onChanged(_DownloadFilter.all),
          ),
          _FilterChip(
            label: l10n.downloaded,
            selected: filter == _DownloadFilter.downloaded,
            onTap: () => onChanged(_DownloadFilter.downloaded),
          ),
          _FilterChip(
            label: l10n.notDownloaded,
            selected: filter == _DownloadFilter.notDownloaded,
            onTap: () => onChanged(_DownloadFilter.notDownloaded),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppTheme.primaryGreen,
        backgroundColor: Colors.white10,
        side: BorderSide(
          color: selected ? AppTheme.lightGreen : Colors.white12,
        ),
        labelStyle: GoogleFonts.poppins(
          color: selected ? Colors.white : Colors.white60,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _DownloadTrackTile extends StatelessWidget {
  final FullSurahTrack track;
  final bool isDownloaded;
  final bool isSelected;
  final bool isCurrent;
  final bool enabled;
  final VoidCallback? onSelected;
  final VoidCallback? onDelete;

  const _DownloadTrackTile({
    required this.track,
    required this.isDownloaded,
    required this.isSelected,
    required this.isCurrent,
    required this.enabled,
    required this.onSelected,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: isCurrent
          ? AppTheme.primaryGreen.withValues(alpha: 0.14)
          : Colors.transparent,
      child: InkWell(
        onTap: enabled ? onSelected : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            children: [
              if (isDownloaded)
                const SizedBox(
                  width: 40,
                  child: Icon(
                    Icons.offline_pin_rounded,
                    color: AppTheme.lightGreen,
                  ),
                )
              else
                Checkbox(
                  value: isSelected,
                  onChanged: enabled && onSelected != null
                      ? (_) => onSelected!()
                      : null,
                  activeColor: AppTheme.primaryGreen,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${track.chapterId}. ${track.name}',
                      style: GoogleFonts.poppins(
                        color: track.isAvailable || isDownloaded
                            ? Colors.white
                            : Colors.white38,
                        fontSize: 15,
                        fontWeight: isCurrent
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    Text(
                      isCurrent
                          ? l10n.downloadingNow
                          : isDownloaded
                          ? l10n.availableOffline
                          : track.isAvailable
                          ? _formatBytes(track.fileSize)
                          : l10n.audioUnavailable,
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
                  color: Colors.grey,
                  fontSize: 25,
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: l10n.deleteDownload,
                  onPressed: enabled ? onDelete : null,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  color: Colors.red[200],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionPanel extends StatelessWidget {
  final int count;
  final int bytes;
  final VoidCallback onStart;

  const _SelectionPanel({
    required this.count,
    required this.bytes,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassCard(
      radius: 18,
      blur: 20,
      borderColor: AppTheme.lightGreen.withValues(alpha: 0.35),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.selectedSurahsCount(count),
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    l10n.estimatedSize(_formatBytes(bytes)),
                    style: GoogleFonts.poppins(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(l10n.download),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchPanel extends ConsumerWidget {
  final BatchDownloadState batch;
  final VoidCallback onResume;

  const _BatchPanel({required this.batch, required this.onResume});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final legacyProgress = batch.current == null
        ? null
        : ref.watch(
            fullSurahDownloadProvider.select(
              (downloads) => downloads[batch.current!.key],
            ),
          );
    final currentProgress = batch.currentProgress > 0
        ? batch.currentProgress
        : legacyProgress?.progress ?? 0;
    final fraction = batch.totalCount <= 0
        ? 0.0
        : ((batch.completedCount + currentProgress) / batch.totalCount).clamp(
            0.0,
            1.0,
          );

    return GlassCard(
      radius: 18,
      blur: 20,
      borderColor: AppTheme.lightGreen.withValues(alpha: 0.35),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    batch.isComplete
                        ? l10n.downloadQueueCompleted(batch.completedCount)
                        : batch.waitingForWifi
                        ? l10n.waitingForWifi
                        : batch.hasError
                        ? l10n.downloadPausedAfterError
                        : batch.isPaused
                        ? l10n.downloadQueuePaused
                        : batch.current?.track.name ?? l10n.downloadQueue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '${(fraction * 100).round()} %',
                  style: GoogleFonts.poppins(
                    color: AppTheme.lightGreen,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            LinearProgressIndicator(
              value: batch.isComplete ? 1 : fraction,
              minHeight: 4,
              borderRadius: BorderRadius.circular(4),
              color: AppTheme.lightGreen,
              backgroundColor: Colors.white12,
            ),
            Row(
              children: [
                Text(
                  l10n.batchDownloadCount(
                    batch.completedCount,
                    batch.totalCount,
                  ),
                  style: GoogleFonts.poppins(
                    color: Colors.white38,
                    fontSize: 9,
                  ),
                ),
                const Spacer(),
                if (!batch.isComplete)
                  IconButton(
                    tooltip: batch.isPaused
                        ? l10n.resumeDownloads
                        : l10n.pauseDownloads,
                    onPressed: batch.isPaused
                        ? onResume
                        : () => ref
                              .read(fullSurahBatchDownloadProvider.notifier)
                              .pause(),
                    icon: Icon(
                      batch.isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      color: AppTheme.lightGreen,
                    ),
                  ),
                IconButton(
                  tooltip: batch.isComplete
                      ? l10n.close
                      : l10n.cancelAllDownloads,
                  onPressed: () => ref
                      .read(fullSurahBatchDownloadProvider.notifier)
                      .cancelAll(),
                  icon: Icon(
                    batch.isComplete
                        ? Icons.close_rounded
                        : Icons.stop_circle_outlined,
                    color: batch.isComplete ? Colors.white60 : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 MB';
  final megabytes = bytes / (1024 * 1024);
  if (megabytes < 1024) {
    return '${megabytes.toStringAsFixed(megabytes >= 10 ? 0 : 1)} MB';
  }
  return '${(megabytes / 1024).toStringAsFixed(1)} GB';
}
