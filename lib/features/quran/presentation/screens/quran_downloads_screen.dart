import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/download_queue_notifier.dart';
import '../../domain/audio_catalog.dart';
import '../../domain/download_queue.dart';
import '../../domain/download_rules.dart';
import '../widgets/delete_all_dialog.dart';
import '../widgets/delete_download_dialog.dart';
import '../widgets/download_action_bar.dart';
import '../widgets/download_confirm_dialog.dart';
import '../widgets/download_filters.dart';
import '../widgets/downloadable_surah_tile.dart';
import '../widgets/downloads_header.dart';
import '../widgets/queue_status_card.dart';

/// Offline management of a reciter's surahs (docs/05 §3 QuranDownloads,
/// PRD M11). While mounted it keeps the native queue polled (DEF-15).
class QuranDownloadsScreen extends ConsumerStatefulWidget {
  const QuranDownloadsScreen({
    super.key,
    required this.reciterId,
    required this.reciterName,
    required this.tracks,
  });

  final int reciterId;
  final String reciterName;
  final List<FullSurahTrack> tracks;

  @override
  ConsumerState<QuranDownloadsScreen> createState() =>
      _QuranDownloadsScreenState();
}

class _QuranDownloadsScreenState extends ConsumerState<QuranDownloadsScreen> {
  late final DownloadQueueNotifier _queue;
  final Set<int> _selected = {};
  DownloadFilter _filter = DownloadFilter.all;

  /// Room left under the list for the action bar.
  static const double _barClearance = AppSpacing.space96 + AppSpacing.space40;

  @override
  void initState() {
    super.initState();
    _queue = ref.read(downloadQueueProvider.notifier)..attachScreen();
  }

  @override
  void dispose() {
    _queue.detachScreen();
    super.dispose();
  }

  void _toggle(int chapterId) => setState(
    () => _selected.contains(chapterId)
        ? _selected.remove(chapterId)
        : _selected.add(chapterId),
  );

  Future<void> _download() async {
    final chosen = widget.tracks
        .where((track) => _selected.contains(track.chapterId))
        .toList();
    final confirmed = await confirmBatchDownload(
      context,
      count: chosen.length,
      bytes: selectionBytes(widget.tracks, _selected),
    );
    if (!confirmed || !mounted) return;
    final outcome = await _queue.start(
      reciterId: widget.reciterId,
      tracks: chosen,
    );
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    switch (outcome) {
      case DownloadStartOutcome.started:
        setState(_selected.clear);
      case DownloadStartOutcome.noWifi:
        setState(_selected.clear);
        _snack(l10n.waitingForWifi);
      case DownloadStartOutcome.insufficientStorage:
        final queue = ref.read(downloadQueueProvider);
        _snack(
          l10n.insufficientStorageForDownloads(
            formatStorageSize(queue.requiredBytes),
            formatStorageSize(queue.availableBytes),
          ),
        );
      case DownloadStartOutcome.conflict:
        _snack(l10n.downloadAlreadyQueued);
      case DownloadStartOutcome.empty:
        break;
    }
  }

  Future<void> _delete(FullSurahTrack track) async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDeleteDownload(context, track.name) || !mounted) return;
    final outcome = await _queue.deleteSurah(widget.reciterId, track.chapterId);
    _snack(
      outcome == DownloadDeleteOutcome.deleted
          ? l10n.downloadDeleted
          : l10n.downloadAlreadyQueued,
    );
  }

  Future<void> _deleteAll() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDeleteAllDownloads(context) || !mounted) return;
    final outcome = await _queue.deleteAll(widget.reciterId);
    _snack(
      outcome == DownloadDeleteOutcome.deleted
          ? l10n.allDownloadsDeleted
          : l10n.downloadAlreadyQueued,
    );
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final downloadedAsync = ref.watch(
      downloadedSurahsProvider(widget.reciterId),
    );
    final files = downloadedAsync.valueOrNull ?? const <int, int>{};
    final downloaded = files.keys.toSet();
    final (:hasQueue, :wifiOnly) = ref.watch(
      downloadQueueProvider.select(
        (queue) => (hasQueue: queue.hasQueue, wifiOnly: queue.wifiOnly),
      ),
    );
    final visible = filterDownloadTracks(widget.tracks, _filter, downloaded);
    final selectable = hasQueue || downloadedAsync.isLoading
        ? const <int>{}
        : selectableChapters(visible, downloaded);
    final bottom = _barClearance + MediaQuery.paddingOf(context).bottom;
    return AppScaffold(
      body: Column(
        children: [
          AppTopBar.page(
            title: l10n.quranDownloads,
            subtitle: widget.reciterName,
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenMargin,
                        ),
                        sliver: SliverList.list(
                          children: [
                            DownloadsHeader(
                              downloadedCount: files.length,
                              storageBytes: storageUsed(files),
                              loading: downloadedAsync.isLoading,
                              wifiOnly: wifiOnly,
                              onWifiOnlyChanged: hasQueue
                                  ? null
                                  : (value) =>
                                        unawaited(_queue.setWifiOnly(value)),
                            ),
                            const QueueSection(),
                            const SizedBox(height: AppSpacing.cardGap),
                            DownloadFilters(
                              filter: _filter,
                              onChanged: (filter) =>
                                  setState(() => _filter = filter),
                            ),
                            const SizedBox(height: AppSpacing.space8),
                          ],
                        ),
                      ),
                      if (downloadedAsync.hasError)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: ErrorState(
                            error: downloadedAsync.error!,
                            onRetry: () => ref.invalidate(
                              downloadedSurahsProvider(widget.reciterId),
                            ),
                          ),
                        )
                      else if (visible.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EmptyState(
                            icon: Icons.cloud_download_outlined,
                            title: l10n.downloadedSurahsCount(0),
                          ),
                        )
                      else
                        SliverFixedExtentList.builder(
                          itemExtent: DownloadableSurahTile.extent,
                          itemCount: visible.length,
                          itemBuilder: (context, index) {
                            final track = visible[index];
                            final id = track.chapterId;
                            final isDownloaded = downloaded.contains(id);
                            return DownloadableSurahTile(
                              key: ValueKey(id),
                              reciterId: widget.reciterId,
                              track: track,
                              downloaded: isDownloaded,
                              selected: _selected.contains(id),
                              onToggle:
                                  hasQueue || isDownloaded || !track.isAvailable
                                  ? null
                                  : () => _toggle(id),
                              onDelete: isDownloaded
                                  ? () => unawaited(_delete(track))
                                  : null,
                            );
                          },
                        ),
                      SliverPadding(padding: EdgeInsets.only(bottom: bottom)),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: DownloadActionBar(
                    selectedCount: _selected.length,
                    selectedBytes: selectionBytes(widget.tracks, _selected),
                    onSelectVisible: selectable.isEmpty
                        ? null
                        : () => setState(() => _selected.addAll(selectable)),
                    onClearSelection: () => setState(_selected.clear),
                    onDeleteAll: files.isEmpty || hasQueue
                        ? null
                        : () => unawaited(_deleteAll()),
                    onDownload: _selected.isEmpty || hasQueue
                        ? null
                        : () => unawaited(_download()),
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
