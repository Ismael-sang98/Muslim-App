import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/user_theme_scope.dart';

/// Bottom sheet of the Quran screens, in the user's theme (ADR 0003) on
/// the theme's base colour (never a white slab), with a drag handle.
///
/// [tall] sheets take 70 % of the screen for their list; [fitContent]
/// sheets take their content's height, up to [fitContentMaxShare] of the
/// screen, and their content must scroll beyond it.
Future<T?> showQuranSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool tall = false,
  bool fitContent = false,
}) {
  final theme = UserThemeScope.of(context);
  final palette = theme.extension<AppPalette>() ?? AppPalette.dark;
  return showModalBottomSheet<T>(
    context: context,
    sheetAnimationStyle: AppMotion.modalStyle,
    isScrollControlled: tall || fitContent,
    backgroundColor: palette.backgroundBase,
    constraints: tall || fitContent
        ? BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height *
                (tall ? 0.7 : fitContentMaxShare),
          )
        : null,
    builder: (_) => Theme(
      data: theme,
      child: SafeArea(
        child: Column(
          mainAxisSize: tall ? MainAxisSize.max : MainAxisSize.min,
          children: [
            const _Handle(),
            if (tall)
              Expanded(child: Builder(builder: builder))
            else if (fitContent)
              Flexible(child: Builder(builder: builder))
            else
              Builder(builder: builder),
          ],
        ),
      ),
    ),
  );
}

/// Largest share of the screen a `fitContent` sheet takes.
const double fitContentMaxShare = 0.85;

class _Handle extends StatelessWidget {
  const _Handle();

  static const double _width = AppSpacing.space32;
  static const double _height = AppSpacing.space4;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space12),
    child: Container(
      width: _width,
      height: _height,
      decoration: BoxDecoration(
        color: AppPalette.of(context).textMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    ),
  );
}
