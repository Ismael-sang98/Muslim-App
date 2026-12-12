import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_motion.dart';

/// Follows the verse being read in the reader (PRD M9.5): measures the
/// rendered verses, reports the top-most one after [debounce] of stillness
/// and scrolls to a verse even when it is not built yet.
class ReadingPositionTracker {
  ReadingPositionTracker({
    required this.onSettled,
    this.debounce = const Duration(milliseconds: 400),
  }) {
    controller.addListener(_onScroll);
  }

  /// Receives the verse number once scrolling stops.
  final ValueChanged<int> onSettled;
  final Duration debounce;

  final ScrollController controller = ScrollController();

  /// Key of the scrolling list, the reference for positions.
  final GlobalKey viewportKey = GlobalKey();

  final Map<int, GlobalKey> _keys = {};
  Timer? _timer;

  /// Share of the viewport a verse must still cover to count as read.
  static const double _readingLine = 0.12;
  static const int _maxSeekFrames = 24;

  GlobalKey keyFor(int verseNumber) =>
      _keys.putIfAbsent(verseNumber, GlobalKey.new);

  void _onScroll() {
    _timer?.cancel();
    _timer = Timer(debounce, flush);
  }

  /// Reports the current verse now (on closing).
  void flush() {
    _timer?.cancel();
    final verse = currentVerse();
    if (verse != null) onSettled(verse);
  }

  /// Top-most verse still covering the reading line, `null` if none built.
  int? currentVerse() {
    final viewport = viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return null;
    final line = viewport.size.height * _readingLine;
    int? best;
    for (final entry in _keys.entries) {
      final box = entry.value.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final bottom = top + box.size.height;
      if (bottom <= line || top >= viewport.size.height) continue;
      if (best == null || entry.key < best) best = entry.key;
    }
    return best;
  }

  /// Scrolls until [verseNumber] is built, then aligns it near the top.
  Future<void> reveal(
    int verseNumber, {
    Duration duration = Duration.zero,
  }) async {
    for (var frame = 0; frame < _maxSeekFrames; frame++) {
      final target = _keys[verseNumber]?.currentContext;
      if (target != null && target.mounted) {
        await Scrollable.ensureVisible(
          target,
          duration: duration,
          curve: AppMotion.emphasizedCurve,
          alignment: _readingLine / 2,
        );
        return;
      }
      if (!controller.hasClients || !_seekToward(verseNumber)) return;
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// Jumps toward an unbuilt verse, estimating from the built ones.
  bool _seekToward(int verseNumber) {
    final built = [
      for (final entry in _keys.entries)
        if (entry.value.currentContext != null) entry.key,
    ];
    if (built.isEmpty) return false;
    built.sort();
    final position = controller.position;
    final perVerse = position.viewportDimension / built.length;
    final delta = verseNumber > built.last
        ? (verseNumber - built.last) * perVerse
        : (verseNumber - built.first) * perVerse;
    final next = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == position.pixels) return false;
    controller.jumpTo(next);
    return true;
  }

  void dispose() {
    _timer?.cancel();
    controller
      ..removeListener(_onScroll)
      ..dispose();
  }
}
