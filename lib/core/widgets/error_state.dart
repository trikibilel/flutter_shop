/// A shared error state widget for consistent error presentation.
///
/// Displays an error message and optional retry button.
/// The retry button is only shown when a retry callback is supplied.
library;

import 'package:flutter/material.dart';
import 'app_button.dart';
import '../theme/app_tokens.dart';

/// An error state view with message and optional retry action.
class ErrorState extends StatelessWidget {
  /// Creates an [ErrorState].
  ///
  /// [message] is required. [onRetry] is optional — when provided,
  /// a retry button is shown that invokes the callback once per tap.
  const ErrorState({
    super.key,
    required this.message,
    this.icon = Icons.error_outline,
    this.onRetry,
    this.retryLabel = 'Retry',
    this.iconSize = 48,
    this.spacing = AppTokens.spaceLg,
  });

  /// The error message to display.
  final String message;

  /// The icon to display.
  final IconData icon;

  /// Optional retry callback.
  final VoidCallback? onRetry;

  /// Label for the retry button.
  final String retryLabel;

  /// Size of the icon.
  final double iconSize;

  /// Spacing between elements.
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: iconSize,
              color: colors.error,
            ),
            SizedBox(height: spacing),
            Text(
              message,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null && retryLabel.isNotEmpty) ...[
              SizedBox(height: spacing),
              AppButton(
                label: retryLabel,
                onPressed: onRetry,
                style: AppButtonStyle.outline,
                icon: const Icon(Icons.refresh, size: 18),
              ),
            ],
          ],
        ),
      ),
    );
  }
}