import 'package:flutter/material.dart';

/// Shared motion language for the whole application.
///
/// Short durations are reserved for direct feedback, [standard] for state
/// changes, [page] for navigation and [entrance] for staged screen content.
class AppMotion {
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 280);
  static const Duration page = Duration(milliseconds: 300);
  static const Duration entrance = Duration(milliseconds: 420);
  static const Duration scroll = Duration(milliseconds: 450);
  static const Duration ambient = Duration(milliseconds: 1800);

  /// Scale of a card while a finger rests on it.
  static const double pressScale = 0.98;

  /// Vertical offset (fraction of height) sections rise from on entrance.
  static const double entranceRise = 0.06;

  static const Curve curve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Curves.easeInOutCubic;
  static const Curve exitCurve = Curves.easeInCubic;

  static const AnimationStyle modalStyle = AnimationStyle(
    curve: curve,
    duration: page,
    reverseCurve: exitCurve,
    reverseDuration: fast,
  );

  /// [duration], or zero when the user turned animations off (A11Y-07,
  /// docs/05_UI_UX_DESIGN.md §1.9).
  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  static Duration stagger(
    int index, {
    int stepMilliseconds = 45,
    int maximumMilliseconds = 270,
  }) {
    final milliseconds = (index * stepMilliseconds).clamp(
      0,
      maximumMilliseconds,
    );
    return Duration(milliseconds: milliseconds);
  }

  static Widget fadeSlideTransition({
    required Animation<double> animation,
    required Widget child,
  }) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: curve,
      reverseCurve: exitCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.035, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }

  static Widget fadeScaleTransition({
    required Animation<double> animation,
    required Widget child,
  }) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: curve,
      reverseCurve: exitCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
        child: child,
      ),
    );
  }
}

class AppPageTransitionsBuilder extends PageTransitionsBuilder {
  const AppPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;
    return AppMotion.fadeSlideTransition(animation: animation, child: child);
  }
}
