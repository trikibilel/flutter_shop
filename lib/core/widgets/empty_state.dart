/// A shared empty state widget for consistent empty content presentation.
///
/// Displays an icon, title, message, and optional action button.
/// The action button is only shown when an action is supplied.
library;

import 'package:flutter/material.dart';
import 'app_button.dart';
import '../theme/app_tokens.dart';

/// An empty state view with icon, title, message, and optional action.
class EmptyState extends StatelessWidget {
  /// Creates an [EmptyState].
  ///
  /// [title] and [message] are required. [actionLabel] and [onAction] are
  /// optional — when both are provided, an action button is shown.
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    this.iconSize = 64,
    this.spacing = AppTokens.spaceLg,
  });

  /// The title text (shown prominently).
  final String title;

  /// The descriptive message text.
  final String message;

  /// The icon to display.
  final IconData icon;

  /// Optional action button label.
  final String? actionLabel;

  /// Optional action callback.
  final VoidCallback? onAction;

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
              // ignore: deprecated_member_use
              color: colors.onSurfaceVariant.withOpacity(0.5),
            ),
            SizedBox(height: spacing),
            Text(
              title,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTokens.spaceSm),
            Text(
              message,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && actionLabel!.isNotEmpty && onAction != null) ...[
              SizedBox(height: spacing),
              AppButton(
                label: actionLabel!,
                onPressed: onAction,
                style: AppButtonStyle.primary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}