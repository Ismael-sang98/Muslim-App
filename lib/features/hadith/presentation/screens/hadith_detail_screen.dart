import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/app_scaffold.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/hadith_browse_notifiers.dart';
import '../../domain/hadith.dart';
import '../widgets/hadith_detail_actions.dart';
import '../widgets/hadith_page.dart';
import '../widgets/hadith_sheets.dart';

/// The reader (docs/05 §3 HadithDetail): one hadith per page. Every page
/// carries its own edition, so a favourite toggled on it is saved under
/// that edition — even among favourites of mixed languages (DEF-05,
/// TX-11). With a [collection], the page read is remembered for it.
class HadithDetailScreen extends ConsumerStatefulWidget {
  const HadithDetailScreen({
    super.key,
    required this.pages,
    required this.initialIndex,
    this.collection,
    this.sections = const [],
  });

  final List<HadithPage> pages;
  final int initialIndex;
  final String? collection;

  /// Chapters of [collection], to name the chapter of each page.
  final List<HadithSection> sections;

  @override
  ConsumerState<HadithDetailScreen> createState() => _HadithDetailScreenState();
}

class _HadithDetailScreenState extends ConsumerState<HadithDetailScreen> {
  late final PageController _controller = PageController(
    initialPage: _clamped(widget.initialIndex),
  );
  late int _index = _clamped(widget.initialIndex);

  int _clamped(int index) => index.clamp(0, widget.pages.length - 1);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _remember(_index));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _remember(int index) {
    final collection = widget.collection;
    if (collection == null || !mounted) return;
    final number = widget.pages[index].hadith.number;
    unawaited(
      ref.read(hadithProgressProvider(collection).notifier).save(number),
    );
  }

  String? _sectionName(int number) {
    for (final section in widget.sections) {
      if (section.contains(number)) return section.name;
    }
    return null;
  }

  void _onPageChanged(int index) {
    setState(() => _index = index);
    _remember(index);
  }

  void _go(int delta) {
    final duration = AppMotion.of(context, AppMotion.page);
    final target = _clamped(_index + delta);
    if (duration == Duration.zero) {
      _controller.jumpToPage(target);
    } else {
      unawaited(
        _controller.animateToPage(
          target,
          duration: duration,
          curve: AppMotion.emphasizedCurve,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final page = widget.pages[_index];
    return AppScaffold(
      body: Column(
        children: [
          AppTopBar.page(
            title: page.collectionName,
            subtitle: l10n.hadithPosition(_index + 1, widget.pages.length),
            actions: [
              IconButton(
                tooltip: l10n.textSize,
                onPressed: () => unawaited(
                  showHadithTextSize(context, sample: page.hadith.text),
                ),
                icon: const Icon(Icons.format_size_rounded),
              ),
            ],
          ),
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.pages.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) => HadithPageView(
                page: widget.pages[index],
                sectionName: _sectionName(widget.pages[index].hadith.number),
              ),
            ),
          ),
          HadithDetailActions(
            page: page,
            onPrevious: _index > 0 ? () => _go(-1) : null,
            onNext: _index < widget.pages.length - 1 ? () => _go(1) : null,
          ),
        ],
      ),
    );
  }
}
