import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/features/quran/domain/surah.dart';
import 'package:namaz_vakti/features/quran/presentation/widgets/surah_header.dart';

import '../../../helpers/pump_app.dart';

void main() {
  Surah surah(int id) => Surah(
    id: id,
    nameSimple: 'Surah $id',
    nameArabic: 'سورة',
    versesCount: 129,
    translatedName: 'Le repentir',
    meaningLanguage: 'fr',
    revelationPlace: RevelationPlace.madinah,
  );

  testWidgets('opens with the Bismillah, the meaning and the facts', (
    tester,
  ) async {
    await pumpApp(
      tester,
      SurahHeader(surah: surah(2), fontSize: 24),
      locale: const Locale('fr'),
      theme: AppTheme.lightTheme,
    );
    expect(find.text(SurahHeader.bismillah), findsOneWidget);
    expect(find.text('Le repentir'), findsOneWidget);
    expect(find.text('Médinoise · 129 versets'), findsOneWidget);
  });

  testWidgets('no Bismillah before surah 9 (PRD M9.4)', (tester) async {
    await pumpApp(
      tester,
      SurahHeader(surah: surah(9), fontSize: 24),
      locale: const Locale('fr'),
      theme: AppTheme.lightTheme,
    );
    expect(find.text(SurahHeader.bismillah), findsNothing);
  });

  testWidgets('no repeated Bismillah above Al-Fatihah, whose verse 1 it is', (
    tester,
  ) async {
    await pumpApp(
      tester,
      SurahHeader(surah: surah(1), fontSize: 24),
      locale: const Locale('fr'),
      theme: AppTheme.lightTheme,
    );
    expect(find.text(SurahHeader.bismillah), findsNothing);
  });

  testWidgets('the Bismillah sits centred between its rules', (tester) async {
    await pumpApp(
      tester,
      SurahHeader(surah: surah(2), fontSize: 24),
      locale: const Locale('fr'),
      theme: AppTheme.lightTheme,
    );
    final text = tester.getCenter(find.text(SurahHeader.bismillah)).dx;
    final header = tester.getCenter(find.byType(SurahHeader)).dx;
    expect(text, moreOrLessEquals(header, epsilon: 0.5));
  });
}
