import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import '../utils/turkish_text.dart';

/// One choice of a [SelectionSheet].
@immutable
class SelectionItem<T> {
  const SelectionItem(this.value, this.label);

  final T value;
  final String label;
}

/// Searchable picker in a draggable bottom sheet (docs/05_UI_UX_DESIGN.md
/// §2). Its surface is `brandGreenDark` in both themes, so it always renders
/// with the dark theme.
class SelectionSheet<T> extends StatefulWidget {
  const SelectionSheet({
    super.key,
    required this.title,
    required this.items,
    this.selected,
    this.normalize = searchKey,
  });

  final String title;
  final List<SelectionItem<T>> items;

  /// Currently selected value, marked with a check.
  final T? selected;

  /// Folds labels and query before matching; Turkish diacritics and case
  /// are ignored by default.
  final String Function(String) normalize;

  /// Shows the sheet; resolves to the picked value, or `null` if dismissed.
  static Future<T?> show<T>(
    BuildContext context, {
    required String title,
    required List<SelectionItem<T>> items,
    T? selected,
    String Function(String) normalize = searchKey,
  }) => showModalBottomSheet<T>(
    context: context,
    sheetAnimationStyle: AppMotion.modalStyle,
    isScrollControlled: true,
    backgroundColor: AppColors.brandGreenDark,
    builder: (_) => SelectionSheet<T>(
      title: title,
      items: items,
      selected: selected,
      normalize: normalize,
    ),
  );

  @override
  State<SelectionSheet<T>> createState() => _SelectionSheetState<T>();
}

class _SelectionSheetState<T> extends State<SelectionSheet<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = widget.normalize(_query.trim());
    final visible = widget.items
        .where((item) => widget.normalize(item.label).contains(query))
        .toList();
    return Theme(
      data: AppTheme.darkTheme,
      child: Builder(
        builder: (context) {
          final palette = AppPalette.of(context);
          return DraggableScrollableSheet(
            initialChildSize: 0.75,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, controller) => Column(
              children: [
                const _Handle(),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.space16),
                  child: Text(
                    widget.title,
                    style: AppTypography.titleSmall.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenMargin,
                  ),
                  child: TextField(
                    style: AppTypography.body.copyWith(
                      color: palette.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.searchHint,
                      prefixIcon: Icon(Icons.search, color: palette.textMuted),
                    ),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                const SizedBox(height: AppSpacing.space8),
                Expanded(
                  child: visible.isEmpty
                      ? Center(
                          child: Text(
                            l10n.noResults,
                            style: AppTypography.body.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: controller,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemCount: visible.length,
                          itemBuilder: (context, i) => _Option(
                            item: visible[i],
                            selected: visible[i].value == widget.selected,
                          ),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Option<T> extends StatelessWidget {
  const _Option({required this.item, required this.selected});

  final SelectionItem<T> item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return ListTile(
      minTileHeight: AppSpacing.controlHeight,
      selected: selected,
      title: Text(
        item.label,
        style: AppTypography.body.copyWith(
          color: selected ? palette.accentPositive : palette.textPrimary,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      trailing: Icon(
        selected ? Icons.check_rounded : Icons.chevron_right,
        color: selected ? palette.accentPositive : palette.textMuted,
      ),
      onTap: () => Navigator.of(context).pop(item.value),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  static const double _width = 40;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space8),
      child: SizedBox(
        width: _width,
        height: AppRadius.xs,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppPalette.of(context).textMuted.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
        ),
      ),
    );
  }
}
