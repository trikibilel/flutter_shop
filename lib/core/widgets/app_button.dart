/// A shared button widget with consistent styling and loading state.
///
/// This is the single implementation of button surfaces in the app.
/// All screens should use this rather than raw Material buttons.
library;

import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

/// A button that supports primary, secondary, and outline styles
/// with a built-in loading spinner.
class AppButton extends StatelessWidget {
  /// Creates an [AppButton].
  ///
  /// [onPressed] is required unless [isLoading] is true.
  /// When [isLoading] is true, a spinner replaces the label and taps are ignored.
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style = AppButtonStyle.primary,
    this.isLoading = false,
    this.icon,
    this.isFullWidth = false,
    this.semanticLabel,
  });

  /// The button's text label.
  final String label;

  /// Callback when the button is tapped.
  /// Ignored when [isLoading] is true.
  final VoidCallback? onPressed;

  /// Visual style variant.
  final AppButtonStyle style;

  /// Whether to show a loading spinner instead of the label.
  final bool isLoading;

  /// Optional leading icon.
  final Widget? icon;

  /// Whether the button should expand to full width.
  final bool isFullWidth;

  /// Semantic label for accessibility.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final Widget child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getSpinnerColor(theme, colors),
              ),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                icon!,
                const SizedBox(width: AppTokens.spaceSm),
              ],
              Text(label),
            ],
          );

    final ButtonStyle buttonStyle = _getButtonStyle(theme, colors, style);

    Widget button;
    switch (style) {
      case AppButtonStyle.primary:
        button = FilledButton(
          onPressed: isLoading ? null : onPressed,
          style: buttonStyle,
          child: child,
        );
        break;
      case AppButtonStyle.secondary:
        button = FilledButton.tonal(
          onPressed: isLoading ? null : onPressed,
          style: buttonStyle,
          child: child,
        );
        break;
      case AppButtonStyle.outline:
        button = OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: buttonStyle,
          child: child,
        );
        break;
      case AppButtonStyle.text:
        button = TextButton(
          onPressed: isLoading ? null : onPressed,
          style: buttonStyle,
          child: child,
        );
        break;
    }

    // Wrap with Semantics for accessibility label
    if (semanticLabel != null) {
      button = Semantics(
        label: semanticLabel,
        button: true,
        child: button,
      );
    }

    if (isFullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }

  Color _getSpinnerColor(ThemeData theme, ColorScheme colors) {
    return switch (style) {
      AppButtonStyle.primary => colors.onPrimary,
      AppButtonStyle.secondary => colors.onSecondaryContainer,
      AppButtonStyle.outline => colors.primary,
      AppButtonStyle.text => colors.primary,
    };
  }

  ButtonStyle _getButtonStyle(
    ThemeData theme,
    ColorScheme colors,
    AppButtonStyle style,
  ) {
    final BorderRadius radius = BorderRadius.circular(AppTokens.radiusControl);

    return switch (style) {
      AppButtonStyle.primary => FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceLg,
            vertical: AppTokens.spaceMd,
          ),
          minimumSize: const Size(0, 48),
        ),
      AppButtonStyle.secondary => FilledButton.styleFrom(
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceLg,
            vertical: AppTokens.spaceMd,
          ),
          minimumSize: const Size(0, 48),
        ),
      AppButtonStyle.outline => OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceLg,
            vertical: AppTokens.spaceMd,
          ),
          minimumSize: const Size(0, 48),
          side: BorderSide(color: colors.outline, width: 1),
        ),
      AppButtonStyle.text => TextButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: radius),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSm,
          ),
          minimumSize: const Size(0, 40),
        ),
    };
  }
}

/// Visual style variants for [AppButton].
enum AppButtonStyle {
  /// Primary filled button (brand color).
  primary,

  /// Secondary filled button (secondary container color).
  secondary,

  /// Outlined button.
  outline,

  /// Text-only button.
  text,
}