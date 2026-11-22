/// A shared loading view widget for consistent loading presentation.
///
/// Displays a centered circular progress indicator on the theme background.
library;

import 'package:flutter/material.dart';

/// A centered loading indicator on the theme background.
class LoadingView extends StatelessWidget {
  /// Creates a [LoadingView].
  ///
  /// [size] and [strokeWidth] must be positive.
  const LoadingView({super.key, this.size = 40, this.strokeWidth = 3})
      : assert(size > 0, 'size must be positive'),
        assert(strokeWidth > 0, 'strokeWidth must be positive');

  /// Diameter of the progress indicator.
  final double size;

  /// Stroke width of the progress indicator.
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          strokeWidth: strokeWidth,
          valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
          backgroundColor: colors.surfaceContainerHighest,
        ),
      ),
    );
  }
}