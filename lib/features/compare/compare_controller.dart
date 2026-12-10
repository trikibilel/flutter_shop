/// Compare controller for the Computer Shop app.
///
/// Holds up to two selected product IDs and provides methods to add, replace,
/// and clear products. Products are looked up from ProductRepository's cached stream
/// by the ComparePage via StreamBuilder.
library;

import 'package:flutter/foundation.dart' show ChangeNotifier;

/// Controller for product comparison state.
///
/// Manages up to two product IDs in fixed slots (index 0 and 1).
/// Products are resolved by the ComparePage using StreamBuilder on ProductRepository.productsStream.
/// Each slot is independent - clearing one slot doesn't affect the other.
class CompareController extends ChangeNotifier {
  /// Creates a [CompareController].
  ///
  /// [initialProductIds] optionally pre-populates the comparison (max 2, assigned to slots 0 and 1).
  CompareController({
    List<String> initialProductIds = const [],
  }) {
    // Validate and store initial IDs (max 2, no duplicates) - assign to slots 0 and 1
    final uniqueIds = initialProductIds.toSet().take(2).toList();
    for (int i = 0; i < uniqueIds.length; i++) {
      _productIds[i] = uniqueIds[i];
    }
  }

  /// Fixed slots for up to 2 product IDs. Null means slot is empty.
  final List<String?> _productIds = [null, null];

  /// Current product IDs in comparison (non-null entries only, in slot order).
  List<String> get productIds => _productIds.whereType<String>().toList();

  /// Whether a slot (0 or 1) has a product assigned.
  bool hasProductAt(int index) => index >= 0 && index < 2 && _productIds[index] != null;

  /// Gets the product ID at the given index (0 or 1), or null if not set.
  String? productIdAt(int index) => (index >= 0 && index < 2) ? _productIds[index] : null;

  /// Whether the given product ID is already in the comparison.
  bool contains(String productId) => _productIds.contains(productId);

  /// Number of products currently in comparison (0, 1, or 2).
  int get count => _productIds.whereType<String>().length;

  /// Whether the comparison is full (2 products).
  bool get isFull => _productIds[0] != null && _productIds[1] != null;

  /// Whether the comparison is empty.
  bool get isEmpty => _productIds[0] == null && _productIds[1] == null;

  /// Adds a product to the first empty slot.
  ///
  /// If the product is already in comparison, does nothing and returns false.
  /// If comparison is full, does nothing and returns false.
  /// Otherwise adds the product to the first empty slot and returns true.
  bool add(String productId) {
    if (contains(productId)) return false;
    if (isFull) return false;

    // Find first empty slot
    final emptyIndex = _productIds.indexWhere((id) => id == null);
    if (emptyIndex >= 0) {
      _productIds[emptyIndex] = productId;
      notifyListeners();
      return true;
    }
    return false;
  }

  /// Replaces the product at the given slot index with a new product ID.
  ///
  /// [slotIndex] must be 0 or 1.
  /// If [productId] is already in the other slot, does nothing and returns false.
  /// If the slot is empty, adds the product to that slot.
  /// Otherwise replaces the existing product in that slot and returns true.
  bool replace(int slotIndex, String productId) {
    if (slotIndex < 0 || slotIndex > 1) return false;
    if (contains(productId)) return false;

    // If slot is empty, add to it; otherwise replace
    _productIds[slotIndex] = productId;
    notifyListeners();
    return true;
  }

  /// Clears the product at the given slot index.
  ///
  /// [slotIndex] must be 0 or 1.
  /// If the slot is already empty, does nothing.
  /// Other slot is unaffected (independent slots).
  void clear(int slotIndex) {
    if (slotIndex < 0 || slotIndex > 1) return;
    if (_productIds[slotIndex] == null) return;

    _productIds[slotIndex] = null;
    notifyListeners();
  }

  /// Clears all products from the comparison.
  void clearAll() {
    _productIds[0] = null;
    _productIds[1] = null;
    notifyListeners();
  }
}