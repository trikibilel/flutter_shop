/// Sort button widget for the product catalog app bar.
///
/// Provides a dropdown/menu button to cycle through sort modes:
/// "Newest" → "Price ↑" → "Price ↓" → "Newest".
/// Reuses theme tokens for consistent styling.
library;

import 'package:flutter/material.dart';
import 'package:flutter_shop/features/catalog/product_sort.dart'
    show SortMode, sortModeLabel;
import 'package:flutter_shop/core/theme/app_tokens.dart';

/// A sort button for the catalog page app bar.
///
/// - Shows current sort mode as label
/// - Opens a menu to cycle to the next mode
/// - Calls [onChanged] with the new mode when selected
/// - Uses theme tokens for spacing and styling
class CatalogSortButton extends StatelessWidget {
  /// Creates a [CatalogSortButton].
  const CatalogSortButton({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  /// Current sort mode.
  final SortMode mode;

  /// Called when the user selects a new sort mode.
  final ValueChanged<SortMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return PopupMenuButton<SortMode>(
      // Menu items for each sort mode
      itemBuilder: (context) => [
        _buildMenuItem(context, SortMode.newest),
        _buildMenuItem(context, SortMode.priceAsc),
        _buildMenuItem(context, SortMode.priceDesc),
      ],
      onSelected: onChanged,
      // Position menu under the button
      offset: const Offset(0, 40),
      // Use theme's popup menu styling
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
      elevation: AppTokens.elevationLow,
      // Show current mode as the button label
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: AppTokens.spaceSm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _iconForMode(mode),
              size: 20,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: 4),
            Text(
              sortModeLabel(mode),
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more,
              size: 20,
              color: colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<SortMode> _buildMenuItem(BuildContext context, SortMode itemMode) {
    final ThemeData theme = Theme.of(context);
    final bool isSelected = itemMode == mode;

    return PopupMenuItem<SortMode>(
      value: itemMode,
      enabled: !isSelected, // Disable current mode
      child: Row(
        children: [
          Icon(
            _iconForMode(itemMode),
            size: 20,
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Text(
            sortModeLabel(itemMode),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          if (isSelected) ...[
            const Spacer(),
            Icon(
              Icons.check,
              size: 20,
              color: theme.colorScheme.primary,
            ),
          ],
        ],
      ),
    );
  }

  IconData _iconForMode(SortMode m) {
    switch (m) {
      case SortMode.newest:
        return Icons.schedule_outlined;
      case SortMode.priceAsc:
        return Icons.trending_up_outlined;
      case SortMode.priceDesc:
        return Icons.trending_down_outlined;
    }
  }
}