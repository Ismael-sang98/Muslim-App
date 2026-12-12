import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_motion.dart';
import 'app_palette.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

/// Light and dark `ThemeData` built on the design tokens
/// (docs/05_UI_UX_DESIGN.md §1, DEF-23). Both carry an [AppPalette].
abstract final class AppTheme {
  // Legacy aliases for screens not migrated yet (ADR 0003); new code uses
  // AppColors / AppPalette. Removed in the final slice.
  static const Color primaryGreen = AppColors.brandGreen;
  static const Color darkGreen = AppColors.brandGreenDark;
  static const Color accentOrange = AppColors.accentOrange;
  static const Color lightGreen = AppColors.brandGreenLight;
  static const Color lightWhite = AppColors.white;

  static final ThemeData lightTheme = _build(
    Brightness.light,
    AppPalette.light,
  );
  static final ThemeData darkTheme = _build(Brightness.dark, AppPalette.dark);

  static const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.android: AppPageTransitionsBuilder(),
      TargetPlatform.iOS: AppPageTransitionsBuilder(),
      TargetPlatform.macOS: AppPageTransitionsBuilder(),
      TargetPlatform.windows: AppPageTransitionsBuilder(),
      TargetPlatform.linux: AppPageTransitionsBuilder(),
      TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
    },
  );

  static ThemeData _build(Brightness brightness, AppPalette p) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? AppColors.brandGreen : AppColors.brandGreenStrong;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: AppColors.white,
      secondary: p.accentNext,
      onSecondary: isDark ? AppColors.brandGreenDeep : AppColors.white,
      error: AppColors.danger,
      onError: AppColors.white,
      surface: p.surface,
      onSurface: p.textPrimary,
      onSurfaceVariant: p.textSecondary,
      outline: p.glassBorder,
      outlineVariant: p.divider,
      surfaceContainerHighest: p.backgroundGradientTop,
      inverseSurface: p.navBarBg,
      onInverseSurface: AppColors.white,
      inversePrimary: AppColors.brandGreenLight,
    );
    final fieldRadius = BorderRadius.circular(AppRadius.md);
    final controlShape = RoundedRectangleBorder(borderRadius: fieldRadius);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.backgroundBase,
      pageTransitionsTheme: _pageTransitions,
      extensions: [p],
      textTheme: AppTypography.textTheme(
        primary: p.textPrimary,
        secondary: p.textSecondary,
      ),
      iconTheme: IconThemeData(color: p.textPrimary),
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.brandGreenDark,
        foregroundColor: AppColors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: AppTypography.titleLarge.copyWith(
          color: AppColors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xxl),
        ),
        titleTextStyle: AppTypography.title.copyWith(color: p.textPrimary),
        contentTextStyle: AppTypography.body.copyWith(color: p.textSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xxl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.navBarBg,
        contentTextStyle: AppTypography.body.copyWith(color: AppColors.white),
        actionTextColor: AppColors.brandGreenLight,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(
          AppSpacing.screenMargin,
          AppSpacing.space8,
          AppSpacing.screenMargin,
          AppSpacing.space16,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.glassFill,
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: p.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: p.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: primary, width: 2),
        ),
        hintStyle: AppTypography.body.copyWith(color: p.textMuted),
        labelStyle: AppTypography.body.copyWith(color: p.textSecondary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.buttonFilledBg,
          foregroundColor: p.buttonFilledFg,
          elevation: 0,
          minimumSize: const Size(0, AppSpacing.minTouchTarget),
          shape: controlShape,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space24,
            vertical: AppSpacing.space12,
          ),
          textStyle: AppTypography.titleSmall,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accentPositive,
          minimumSize: const Size(0, AppSpacing.minTouchTarget),
          textStyle: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.glassFill,
        selectedColor: AppColors.brandGreen.withValues(alpha: 0.2),
        side: BorderSide(color: p.glassBorder),
        labelStyle: AppTypography.label.copyWith(color: p.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.brandGreen
              : p.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.brandGreen.withValues(alpha: 0.4)
              : p.divider,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brandGreen,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: AppColors.brandGreen.withValues(alpha: 0.3),
        selectionHandleColor: primary,
      ),
    );
  }
}
