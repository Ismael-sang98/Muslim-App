import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/surah.dart';

/// Previous / next surah at the end of the reader.
class SurahNavFooter extends StatelessWidget {
  const SurahNavFooter({
    super.key,
    required this.previous,
    required this.next,
    required this.onOpen,
  });

  final Surah? previous;
  final Surah? next;
  final ValueChanged<Surah> onOpen;

  @override
  Widget build(BuildContext context) {
    final before = previous;
    final after = next;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenMargin,
        AppSpacing.space24,
        AppSpacing.screenMargin,
        AppSpacing.space32,
      ),
      child: Row(
        children: [
          Expanded(
            child: before == null
                ? const SizedBox.shrink()
                : _NavButton(
                    surah: before,
                    icon: Icons.chevron_left_rounded,
                    trailing: false,
                    onPressed: () => onOpen(before),
                  ),
          ),
          const SizedBox(width: AppSpacing.space12),
          Expanded(
            child: after == null
                ? const SizedBox.shrink()
                : _NavButton(
                    surah: after,
                    icon: Icons.chevron_right_rounded,
                    trailing: true,
                    onPressed: () => onOpen(after),
                  ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.surah,
    required this.icon,
    required this.trailing,
    required this.onPressed,
  });

  final Surah surah;
  final IconData icon;
  final bool trailing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return OutlinedButton.icon(
      onPressed: onPressed,
      iconAlignment: trailing ? IconAlignment.end : IconAlignment.start,
      icon: Icon(icon),
      label: Text(
        surah.nameSimple,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.textPrimary,
        textStyle: AppTypography.label,
        minimumSize: const Size.fromHeight(AppSpacing.minTouchTarget),
        side: BorderSide(color: palette.glassBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}
