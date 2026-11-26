/// Compare controller for the Computer Shop app.
///
/// Holds up to two selected product IDs and provides methods to add, replace,
/// and clear products. Products are looked up from ProductRepository's cached stream
/// by the ComparePage via StreamBuilder.
library;

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_shop/data/models/product.dart' show Product;

/// Controller for product comparison state.
///
/// Manages up to two product IDs. Products are resolved by the ComparePage
/// using StreamBuilder on ProductRepository.productsStream.
class CompareController extends ChangeNotifier {
  /// Creates a [CompareController].
  ///
  /// [initialProductIds] optionally pre-populates the comparison (max 2).
  CompareController({
    List<String> initialProductIds = const [],
  }) {
    // Validate and store initial IDs (max 2, no duplicates) - dedupe first, then take
    _productIds = initialProductIds.toSet().take(2).toList();
  }

  List<String> _productIds = [];

  /// Current product IDs in comparison (max 2).
  List<String> get productIds => List.unmodifiable(_productIds);

  /// Whether a slot (0 or 1) has a product assigned.
  bool hasProductAt(int index) => index < _productIds.length;

  /// Gets the product ID at the given index (0 or 1), or null if not set.
  String? productIdAt(int index) => index < _productIds.length ? _productIds[index] : null;

  /// Whether the given product ID is already in the comparison.
  bool contains(String productId) => _productIds.contains(productId);

  /// Number of products currently in comparison (0, 1, or 2).
  int get count => _productIds.length;

  /// Whether the comparison is full (2 products).
  bool get isFull => _productIds.length >= 2;

  /// Whether the comparison is empty.
  bool get isEmpty => _productIds.isEmpty;

  /// Adds a product to the comparison.
  ///
  /// If the product is already in comparison, does nothing and returns false.
  /// If comparison is full, does nothing and returns false.
  /// Otherwise adds the product and returns true.
  bool add(String productId) {
    if (contains(productId)) return false;
    if (isFull) return false;

    _productIds.add(productId);
    notifyListeners();
    return true;
  }

  /// Replaces the product at the given slot index with a new product ID.
  ///
  /// [slotIndex] must be 0 or 1.
  /// If [productId] is already in the other slot, does nothing and returns false.
  /// Otherwise replaces and returns true.
  bool replace(int slotIndex, String productId) {
    if (slotIndex < 0 || slotIndex > 1) return false;
    if (slotIndex >= _productIds.length) return false;
    if (contains(productId)) return false;

    _productIds[slotIndex] = productId;
    notifyListeners();
    return true;
  }

  /// Clears the product at the given slot index.
  ///
  /// [slotIndex] must be 0 or 1.
  /// If the slot is already empty, does nothing.
  void clear(int slotIndex) {
    if (slotIndex < 0 || slotIndex > 1) return;
    if (slotIndex >= _productIds.length) return;

    _productIds.removeAt(slotIndex);
    notifyListeners();
  }

  /// Clears all products from the comparison.
  void clearAll() {
    _productIds.clear();
    notifyListeners();
  }
}