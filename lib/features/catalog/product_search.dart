/// Pure search filtering for the product catalog.
///
/// Filters a list of products by a case-insensitive, trimmed substring match
/// on name or brand. Empty/whitespace-only queries return the input list unchanged.
library;

import 'package:flutter_shop/data/models/product.dart' show Product;

/// Filters [products] by [query] matching against product name or brand.
///
/// - Query is trimmed and lowercased.
/// - Match is case-insensitive substring (`contains`) on `name` OR `brand`.
/// - Empty or whitespace-only query returns [products] unchanged.
/// - Input list is not mutated; a new filtered list is returned.
List<Product> filterProducts(List<Product> products, String query) {
  final trimmed = query.trim().toLowerCase();
  if (trimmed.isEmpty) {
    return products;
  }
  return products.where((p) {
    final name = p.name.toLowerCase();
    final brand = p.brand.toLowerCase();
    return name.contains(trimmed) || brand.contains(trimmed);
  }).toList();
}
