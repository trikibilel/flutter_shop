/// Pure sort function for the product catalog.
///
/// Sorts a list of products by price (ascending/descending) or keeps the
/// default createdAt descending order. Stable sort preserves filtered order
/// for equal prices. Input list is not mutated; a new sorted list is returned.
library;

import 'package:flutter_shop/data/models/product.dart' show Product;

/// Sort mode for the product catalog.
enum SortMode {
  /// Default order: createdAt descending (newest first).
  newest,

  /// Price ascending (lowest first).
  priceAsc,

  /// Price descending (highest first).
  priceDesc,
}

/// Returns the label for a [SortMode] to display in the UI.
String sortModeLabel(SortMode mode) {
  switch (mode) {
    case SortMode.newest:
      return 'Newest';
    case SortMode.priceAsc:
      return 'Price ↑';
    case SortMode.priceDesc:
      return 'Price ↓';
  }
}

/// Returns the next [SortMode] in the cycle.
SortMode nextSortMode(SortMode current) {
  switch (current) {
    case SortMode.newest:
      return SortMode.priceAsc;
    case SortMode.priceAsc:
      return SortMode.priceDesc;
    case SortMode.priceDesc:
      return SortMode.newest;
  }
}

/// Sorts [products] according to [mode].
///
/// - [SortMode.newest]: keeps the input order (assumed to be createdAt desc from repository)
/// - [SortMode.priceAsc]: sorts by price ascending, stable for equal prices
/// - [SortMode.priceDesc]: sorts by price descending, stable for equal prices
/// - Input list is not mutated; a new sorted list is returned
List<Product> sortProducts(List<Product> products, SortMode mode) {
  switch (mode) {
    case SortMode.newest:
      // Repository already returns createdAt desc; return unchanged
      return List<Product>.from(products);

    case SortMode.priceAsc:
      final sorted = List<Product>.from(products);
      sorted.sort((a, b) {
        final cmp = a.price.compareTo(b.price);
        return cmp;
      });
      return sorted;

    case SortMode.priceDesc:
      final sorted = List<Product>.from(products);
      sorted.sort((a, b) {
        final cmp = b.price.compareTo(a.price);
        return cmp;
      });
      return sorted;
  }
}