/// Page transition utilities for smooth, fluid navigation animations.
///
/// Provides custom transition pages for [GoRouter] with fade + slide animations
/// that feel more polished than the default platform transitions.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Default duration for page transitions.
const Duration _defaultTransitionDuration = Duration(milliseconds: 300);

/// Default reverse duration for page transitions (slightly faster for natural feel).
const Duration _defaultReverseTransitionDuration = Duration(milliseconds: 250);

/// Curve for forward transitions.
const Curve _forwardCurve = Curves.easeOutCubic;

/// Curve for reverse transitions.
const Curve _reverseCurve = Curves.easeInCubic;

/// Creates a custom transition page with a fade + slide up animation.
///
/// This is the primary transition used throughout the app for a smooth,
/// modern feel. The new page fades in while sliding up slightly, and the
/// old page fades out while sliding down slightly.
///
/// [child] - The page content to animate.
/// [key] - The page key (required by GoRouter).
/// [transitionDuration] - Duration of the forward transition.
/// [reverseTransitionDuration] - Duration of the reverse transition.
/// [forwardCurve] - Curve for the forward animation.
/// [reverseCurve] - Curve for the reverse animation.
/// [slideOffset] - Vertical slide offset (as fraction of screen height).
///   Default is 0.1 (10% of screen height).
CustomTransitionPage<T> createFadeSlidePage<T>({
  required Widget child,
  required LocalKey key,
  Duration transitionDuration = _defaultTransitionDuration,
  Duration reverseTransitionDuration = _defaultReverseTransitionDuration,
  Curve forwardCurve = _forwardCurve,
  Curve reverseCurve = _reverseCurve,
  double slideOffset = 0.1,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: transitionDuration,
    reverseTransitionDuration: reverseTransitionDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Fade animation
      final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      // Slide animation (vertical)
      final slideAnimation = Tween<Offset>(
        begin: Offset(0, slideOffset),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: animation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      // Reverse slide for the outgoing page (slightly different for depth)
      final reverseSlideAnimation = Tween<Offset>(
        begin: Offset.zero,
        end: Offset(0, -slideOffset * 0.5),
      ).animate(
        CurvedAnimation(
          parent: secondaryAnimation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      return SlideTransition(
        position: animation.isDismissed ? reverseSlideAnimation : slideAnimation,
        child: FadeTransition(
          opacity: fadeAnimation,
          child: child,
        ),
      );
    },
  );
}

/// Creates a custom transition page with a pure fade animation.
///
/// Useful for modal-like transitions, dialogs, or when you want a subtler
/// transition without the slide motion.
CustomTransitionPage<T> createFadePage<T>({
  required Widget child,
  required LocalKey key,
  Duration transitionDuration = _defaultTransitionDuration,
  Duration reverseTransitionDuration = _defaultReverseTransitionDuration,
  Curve forwardCurve = _forwardCurve,
  Curve reverseCurve = _reverseCurve,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: transitionDuration,
    reverseTransitionDuration: reverseTransitionDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      return FadeTransition(
        opacity: fadeAnimation,
        child: child,
      );
    },
  );
}

/// Creates a custom transition page with a slide-from-right animation.
///
/// Useful for drill-down navigation (master-detail), where the new page
/// slides in from the right and the old page slides out to the left.
CustomTransitionPage<T> createSlideFromRightPage<T>({
  required Widget child,
  required LocalKey key,
  Duration transitionDuration = _defaultTransitionDuration,
  Duration reverseTransitionDuration = _defaultReverseTransitionDuration,
  Curve forwardCurve = _forwardCurve,
  Curve reverseCurve = _reverseCurve,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: transitionDuration,
    reverseTransitionDuration: reverseTransitionDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final slideAnimation = Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: animation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      final reverseSlideAnimation = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.3, 0.0),
      ).animate(
        CurvedAnimation(
          parent: secondaryAnimation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      return SlideTransition(
        position: animation.isDismissed ? reverseSlideAnimation : slideAnimation,
        child: FadeTransition(
          opacity: fadeAnimation,
          child: child,
        ),
      );
    },
  );
}

/// Creates a custom transition page with a scale + fade animation.
///
/// The new page scales up from 95% to 100% while fading in, creating a
/// "zoom" effect that works well for important transitions (e.g., opening
/// a detail page from a card).
CustomTransitionPage<T> createScaleFadePage<T>({
  required Widget child,
  required LocalKey key,
  Duration transitionDuration = _defaultTransitionDuration,
  Duration reverseTransitionDuration = _defaultReverseTransitionDuration,
  Curve forwardCurve = _forwardCurve,
  Curve reverseCurve = _reverseCurve,
  double beginScale = 0.95,
}) {
  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: transitionDuration,
    reverseTransitionDuration: reverseTransitionDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final scaleAnimation = Tween<double>(begin: beginScale, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      final fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: animation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      // Reverse scale for outgoing page
      final reverseScaleAnimation = Tween<double>(begin: 1.0, end: beginScale).animate(
        CurvedAnimation(
          parent: secondaryAnimation,
          curve: forwardCurve,
          reverseCurve: reverseCurve,
        ),
      );

      return ScaleTransition(
        scale: animation.isDismissed ? reverseScaleAnimation : scaleAnimation,
        child: FadeTransition(
          opacity: fadeAnimation,
          child: child,
        ),
      );
    },
  );
}

/// Enum defining the available transition types for consistent usage.
enum PageTransitionType {
  /// Fade + subtle slide up (default, most versatile).
  fadeSlide,

  /// Pure fade (subtle, good for modals).
  fade,

  /// Slide from right (master-detail pattern).
  slideFromRight,

  /// Scale + fade (zoom effect, good for detail views).
  scaleFade,
}

/// Creates a [CustomTransitionPage] based on the specified transition type.
///
/// This is a convenience factory for creating transitions consistently
/// throughout the app based on the route's semantic purpose.
CustomTransitionPage<T> createPageTransition<T>({
  required Widget child,
  required LocalKey key,
  required PageTransitionType type,
  Duration transitionDuration = _defaultTransitionDuration,
  Duration reverseTransitionDuration = _defaultReverseTransitionDuration,
}) {
  switch (type) {
    case PageTransitionType.fadeSlide:
      return createFadeSlidePage<T>(
        child: child,
        key: key,
        transitionDuration: transitionDuration,
        reverseTransitionDuration: reverseTransitionDuration,
      );
    case PageTransitionType.fade:
      return createFadePage<T>(
        child: child,
        key: key,
        transitionDuration: transitionDuration,
        reverseTransitionDuration: reverseTransitionDuration,
      );
    case PageTransitionType.slideFromRight:
      return createSlideFromRightPage<T>(
        child: child,
        key: key,
        transitionDuration: transitionDuration,
        reverseTransitionDuration: reverseTransitionDuration,
      );
    case PageTransitionType.scaleFade:
      return createScaleFadePage<T>(
        child: child,
        key: key,
        transitionDuration: transitionDuration,
        reverseTransitionDuration: reverseTransitionDuration,
      );
  }
}

/// Recommended transition types for common navigation patterns.
class TransitionRecommendations {
  /// Fade + slide - best for general navigation between peer pages.
  static const PageTransitionType peerNavigation = PageTransitionType.fadeSlide;

  /// Slide from right - best for drill-down (list -> detail).
  static const PageTransitionType drillDown = PageTransitionType.slideFromRight;

  /// Scale + fade - best for card -> detail expansions.
  static const PageTransitionType cardExpansion = PageTransitionType.scaleFade;

  /// Pure fade - best for modals, dialogs, overlays.
  static const PageTransitionType modal = PageTransitionType.fade;

  /// Fade + slide - best for auth flows (login, register, etc.).
  static const PageTransitionType authFlow = PageTransitionType.fadeSlide;

  /// Fade + slide - best for admin flows.
  static const PageTransitionType adminFlow = PageTransitionType.fadeSlide;
}
