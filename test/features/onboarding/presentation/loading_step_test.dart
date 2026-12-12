import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:namaz_vakti/core/theme/app_theme.dart';
import 'package:namaz_vakti/core/widgets/app_scaffold.dart';
import 'package:namaz_vakti/features/onboarding/presentation/widgets/loading_step.dart';

import '../../../helpers/pump_app.dart';

void main() {
  testWidgets('completing step is centred, not shrunk to its text', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const AppScaffold(safeArea: false, body: LoadingStep()),
      theme: AppTheme.lightTheme,
    );
    await tester.pump(const Duration(seconds: 1));
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    final title = tester.getCenter(find.byType(Text).first);
    final spinner = tester.getCenter(find.byType(CircularProgressIndicator));
    expect(title.dx, moreOrLessEquals(screen.width / 2, epsilon: 1));
    expect(spinner.dx, moreOrLessEquals(screen.width / 2, epsilon: 1));
  });
}
