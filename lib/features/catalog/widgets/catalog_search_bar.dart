/// Search bar widget for the product catalog.
///
/// Provides a search field with hint text, search icon, and a clear (×) button
/// that appears when the query is non-empty. Reuses theme's inputDecorationTheme.
library;

import 'package:flutter/material.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';

/// A search bar for the catalog page.
///
/// - Search icon prefix
/// - Hint text: "Search by name or brand"
/// - Trailing clear (×) button when query is non-empty (trimmed)
/// - Calls [onChanged] on every text change
/// - Accepts the [controller] owned by the catalog page
class CatalogSearchBar extends StatelessWidget {
  /// Creates a [CatalogSearchBar].
  const CatalogSearchBar({
    super.key,
    required this.onChanged,
    required this.controller,
    this.hintText = 'Search by name or brand',
  });

  /// Called when the search text changes.
  final ValueChanged<String> onChanged;

  /// Controller holding the current query; owned by the catalog page.
  final TextEditingController controller;

  /// Hint text shown when the field is empty.
  final String hintText;

  @override
  Widget build(BuildContext context) {
    // Build the clear button widget; the parent rebuilds on every query change.
    // Use trimmed check so whitespace-only queries don't show a clear button
    // (filtering treats whitespace as empty).
    Widget? trailingIcon;
    if (controller.text.trim().isNotEmpty) {
      trailingIcon = IconButton(
        icon: const Icon(Icons.clear),
        tooltip: 'Clear search',
        onPressed: () {
          controller.clear();
          onChanged('');
        },
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppTokens.spaceMd,
        AppTokens.spaceSm,
        AppTokens.spaceMd,
        AppTokens.spaceSm,
      ),
      child: Semantics(
        // Explicit label for screen readers; remains stable regardless of input.
        label: 'Search products by name or brand',
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: trailingIcon,
          ),
          textInputAction: TextInputAction.search,
        ),
      ),
    );
  }
}
