import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// The single screen header (ADR 0004, docs/05 §2). [AppTopBar.tab]: large
/// `headline` title for a tab root; [AppTopBar.page]: back button (localized
/// tooltip) and `title` for a pushed page. Never centred nor uppercase.
class AppTopBar extends StatelessWidget {
  const AppTopBar.tab({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  }) : _page = false;

  const AppTopBar.page({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  }) : _page = true;

  final String title;
  final String? subtitle;

  /// Trailing `IconButton`s, each with a localized `tooltip`.
  final List<Widget> actions;
  final bool _page;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final sub = subtitle;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        _page ? AppSpacing.space4 : AppSpacing.screenMargin,
        AppSpacing.space8,
        AppSpacing.space4,
        AppSpacing.space8,
      ),
      child: Row(
        children: [
          if (_page)
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              color: palette.textPrimary,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.maybePop(context),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (_page ? AppTypography.title : AppTypography.headline)
                            .copyWith(color: palette.textPrimary),
                  ),
                ),
                if (sub != null && sub.isNotEmpty)
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}
