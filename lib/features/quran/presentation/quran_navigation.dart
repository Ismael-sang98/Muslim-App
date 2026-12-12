import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/quran_providers.dart';
import '../domain/surah.dart';
import 'screens/surah_screen.dart';

/// Opens the reader on [surah], scrolled to [verseNumber] when given.
Future<void> openSurah(BuildContext context, Surah surah, {int? verseNumber}) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SurahScreen(
          surah: surah,
          targetVerseNumber: verseNumber == null
              ? null
              : surah.clampVerse(verseNumber),
        ),
      ),
    );

/// Opens the reader on the surah [surahId] once the chapter list is known;
/// does nothing when it cannot be resolved.
void openSurahById(
  BuildContext context,
  WidgetRef ref,
  int surahId, {
  int? verseNumber,
}) {
  unawaited(
    ref.read(surahProvider(surahId).future).then((surah) {
      if (surah == null || !context.mounted) return;
      unawaited(openSurah(context, surah, verseNumber: verseNumber));
    }, onError: (Object _) {}),
  );
}
