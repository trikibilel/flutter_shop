/// A shared price display widget for consistent price formatting.
///
/// Formats values as TND (Tunisian Dinar) with three decimal places
/// and the 'DT' suffix. Negative or non-finite values render as '—'.
library;

import 'package:flutter/material.dart';
import '../utils/formatters.dart';

/// A price tag widget displaying a formatted TND amount.
class PriceTag extends StatelessWidget {
  /// Creates a [PriceTag].
  ///
  /// [price] is the numeric value to display. Negative or non-finite
  /// values render as '—'.
  const PriceTag({
    super.key,
    required this.price,
    this.style,
  });

  /// The price value in TND.
  final num price;

  /// Optional text style override.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final String formatted = formatPriceTND(price);
    final bool isInvalid = formatted == '—';

    return Text(
      formatted,
      style: (style ?? theme.textTheme.titleMedium)?.copyWith(
        color: isInvalid ? colors.onSurfaceVariant : colors.primary,
        fontWeight: FontWeight.w600,
        fontFamily: 'Roboto',
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// A compact price tag for list items and dense layouts.
class CompactPriceTag extends StatelessWidget {
  /// Creates a [CompactPriceTag].
  ///
  /// [price] is the numeric value to display. Negative or non-finite
  /// values render as '—'.
  const CompactPriceTag({
    super.key,
    required this.price,
    this.style,
  });

  /// The price value in TND.
  final num price;

  /// Optional text style override.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final String formatted = formatPriceTND(price);
    final bool isInvalid = formatted == '—';

    return Text(
      formatted,
      style: (style ?? theme.textTheme.labelLarge)?.copyWith(
        color: isInvalid ? colors.onSurfaceVariant : colors.primary,
        fontWeight: FontWeight.w600,
        fontFamily: 'Roboto',
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}