/// Stock indicator widget for product cards.
///
/// Displays stock status as a text badge with color coding:
/// - "In Stock" (green) for stock > 10
/// - "Low Stock" (amber) for stock 1-10
/// - "Out of Stock" (red) for stock = 0
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_tokens.dart';

/// A stock indicator badge showing availability status.
class StockIndicator extends StatelessWidget {
  /// Creates a [StockIndicator].
  ///
  /// [stock] is the current stock quantity.
  const StockIndicator({
    super.key,
    required this.stock,
  });

  /// The current stock quantity.
  final int stock;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final StockStatus status = _getStatus(stock);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSm,
        vertical: AppTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: status.backgroundColor(colors),
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
      child: Text(
        status.label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: status.textColor(colors),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  StockStatus _getStatus(int stock) {
    if (stock <= 0) return StockStatus.outOfStock;
    if (stock <= 10) return StockStatus.lowStock;
    return StockStatus.inStock;
  }
}

/// Stock status with associated labels and colors.
enum StockStatus {
  /// Plenty of stock available.
  inStock(
    label: 'In Stock',
    lightBg: Color(0xFFE8F5E9),
    lightText: Color(0xFF1B5E20),
    darkBg: Color(0xFF1B5E20),
    darkText: Color(0xFFE8F5E9),
  ),

  /// Low stock, running out soon.
  lowStock(
    label: 'Low Stock',
    lightBg: Color(0xFFFFF3E0),
    lightText: Color(0xFFE65100),
    darkBg: Color(0xFFFFF3E0),
    darkText: Color(0xFFE65100),
  ),

  /// No stock available.
  outOfStock(
    label: 'Out of Stock',
    lightBg: Color(0xFFFBE9E7),
    lightText: Color(0xFFB71C1C),
    darkBg: Color(0xFFB71C1C),
    darkText: Color(0xFFFBE9E7),
  );

  const StockStatus({
    required this.label,
    required this.lightBg,
    required this.lightText,
    required this.darkBg,
    required this.darkText,
  });

  final String label;
  final Color lightBg;
  final Color lightText;
  final Color darkBg;
  final Color darkText;

  Color backgroundColor(ColorScheme colors) {
    return colors.brightness == Brightness.light ? lightBg : darkBg;
  }

  Color textColor(ColorScheme colors) {
    return colors.brightness == Brightness.light ? lightText : darkText;
  }
}