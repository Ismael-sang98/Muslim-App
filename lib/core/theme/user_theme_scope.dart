import 'package:flutter/widgets.dart';
import 'package:flutter/material.dart' show Theme, ThemeData;

/// Carries the theme the user chose (light, dark or system-resolved) past
/// the app-wide dark default of screens not migrated yet (ADR 0003).
///
/// `AppScaffold` re-applies it, so migrated screens follow the user's mode.
class UserThemeScope extends InheritedWidget {
  const UserThemeScope({super.key, required this.theme, required super.child});

  final ThemeData theme;

  /// The user's theme, or the ambient theme when no scope is installed
  /// (tests, isolated widgets).
  static ThemeData of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UserThemeScope>()?.theme ??
      Theme.of(context);

  @override
  bool updateShouldNotify(UserThemeScope oldWidget) => theme != oldWidget.theme;
}
