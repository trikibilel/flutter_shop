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
/// - Trailing clear (×) button when query is non-empty
/// - Calls [onChanged] on every text change
/// - Accepts an optional [controller] for external control/clearing
class CatalogSearchBar extends StatelessWidget {
  /// Creates a [CatalogSearchBar].
  const CatalogSearchBar({
    super.key,
    required this.onChanged,
    this.controller,
    this.hintText = 'Search by name or brand',
  });

  /// Called when the search text changes.
  final ValueChanged<String> onChanged;

  /// Optional controller for programmatic control (e.g., clearing).
  final TextEditingController? controller;

  /// Hint text shown when the field is empty.
  final String hintText;

  @override
  Widget build(BuildContext context) {
    final effectiveController = controller ?? TextEditingController();

    // Build the clear button widget
    Widget? trailingIcon;
    if (effectiveController.text.isNotEmpty) {
      trailingIcon = IconButton(
        icon: const Icon(Icons.clear),
        tooltip: 'Clear search',
        onPressed: () {
          effectiveController.clear();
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
      child: TextField(
        controller: effectiveController,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: trailingIcon,
          filled: true,
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppTokens.spaceMd,
            vertical: AppTokens.spaceSm,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTokens.radiusControl),
            borderSide: BorderSide.none,
          ),
        ),
        textInputAction: TextInputAction.search,
      ),
    );
  }
}