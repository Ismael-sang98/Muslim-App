import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/hadith_browse_notifiers.dart';
import '../domain/hadith.dart';
import 'screens/hadith_detail_screen.dart';
import 'screens/hadith_screen.dart';

/// Opens HadithHome (docs/03), on [initialCollection] and with
/// [initialQuery] typed when given; any previous search is cleared.
Future<void> openHadithHome(
  BuildContext context,
  WidgetRef ref, {
  String? initialCollection,
  String? initialQuery,
}) {
  final collection = initialCollection;
  if (collection != null) {
    ref.read(hadithCollectionProvider.notifier).select(collection);
  }
  ref.read(hadithShowFavoritesProvider.notifier).show(false);
  ref.read(hadithQueryProvider.notifier).update(initialQuery ?? '');
  return Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const HadithScreen()));
}

/// Opens the reader on [pages] at [initialIndex]. With a [collection], the
/// hadith read is remembered for it (resume banner).
Future<void> openHadithReader(
  BuildContext context, {
  required List<HadithPage> pages,
  required int initialIndex,
  String? collection,
  List<HadithSection> sections = const [],
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => HadithDetailScreen(
      pages: pages,
      initialIndex: initialIndex,
      collection: collection,
      sections: sections,
    ),
  ),
);
