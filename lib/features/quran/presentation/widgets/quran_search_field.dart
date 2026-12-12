import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../l10n/app_localizations.dart';

/// Search field of the Quran screen: surah names, verse text or `S:V`.
class QuranSearchField extends StatelessWidget {
  const QuranSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.hintText,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  /// Placeholder; the Quran search hint by default.
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final l10n = AppLocalizations.of(context);
    final radius = BorderRadius.circular(AppRadius.md);
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTypography.body.copyWith(color: palette.textPrimary),
      cursorColor: palette.accentPositive,
      decoration: InputDecoration(
        hintText: hintText ?? l10n.quranSearchHint,
        hintStyle: AppTypography.body.copyWith(color: palette.textMuted),
        prefixIcon: Icon(Icons.search_rounded, color: palette.textMuted),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
                  icon: Icon(Icons.close_rounded, color: palette.textMuted),
                  onPressed: onClear,
                ),
        ),
        filled: true,
        fillColor: palette.glassFill,
        contentPadding: const EdgeInsets.symmetric(
          vertical: AppSpacing.space12,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: palette.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: palette.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: palette.accentPositive),
        ),
      ),
    );
  }
}
