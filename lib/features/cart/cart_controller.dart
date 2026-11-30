/// Cart controller for the Computer Shop app.
///
/// Manages the local shopping cart using ChangeNotifier with shared_preferences
/// JSON persistence (architecture D1). Cart works for guests (no auth required)
/// and persists across app restarts. Cleared on logout.
library;

import 'dart:convert' show jsonDecode, jsonEncode;

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import 'cart_item.dart';

/// Key for shared_preferences storage.
const String _cartPrefsKey = 'flutter_shop_cart';

/// Controller for the shopping cart state.
class CartController extends ChangeNotifier {
  /// Creates a [CartController] and loads persisted cart.
  CartController() {
    _load();
  }

  List<CartItem> _items = [];

  /// Unmodifiable view of cart items.
  List<CartItem> get items => List.unmodifiable(_items);

  /// Total quantity across all lines.
  int get totalQty => _items.fold(0, (sum, item) => sum + item.quantity);

  /// Whether the cart is empty.
  bool get isEmpty => _items.isEmpty;

  /// Total price of all items.
  num get totalPrice => _items.fold<num>(0, (sum, item) => sum + item.lineTotal);

  /// Adds a product to the cart.
  ///
  /// If the product is already in the cart, increments quantity (capped at stock).
  /// If the product is out of stock, does nothing and returns false.
  /// Returns true if the item was added or quantity incremented.
  bool add({
    required String productId,
    required String name,
    required String brand,
    required num price,
    required String? imageUrl,
    required int stock,
  }) {
    // Out of stock - cannot add
    if (stock <= 0) {
      return false;
    }

    final existingIndex = _items.indexWhere((item) => item.productId == productId);

    if (existingIndex >= 0) {
      // Product already in cart - increment if under stock cap
      final existing = _items[existingIndex];
      if (existing.quantity < stock) {
        _items[existingIndex] = existing.copyWith(quantity: existing.quantity + 1);
        _save();
        notifyListeners();
        return true;
      }
      // At stock cap - no-op
      return false;
    }

    // New product - add with quantity 1
    _items.add(CartItem(
      productId: productId,
      name: name,
      brand: brand,
      price: price,
      imageUrl: imageUrl,
      stock: stock,
      quantity: 1,
    ));
    _save();
    notifyListeners();
    return true;
  }

  /// Removes a product from the cart entirely.
  void remove(String productId) {
    _items.removeWhere((item) => item.productId == productId);
    _save();
    notifyListeners();
  }

  /// Sets the quantity for a product.
  ///
  /// [quantity] must be between 0 and the item's stock.
  /// If 0, removes the item.
  /// If > stock, caps at stock.
  void setQuantity(String productId, int quantity) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index < 0) return;

    final item = _items[index];
    final cappedQty = quantity.clamp(0, item.stock);

    if (cappedQty <= 0) {
      _items.removeAt(index);
    } else {
      _items[index] = item.copyWith(quantity: cappedQty);
    }
    _save();
    notifyListeners();
  }

  /// Increments quantity by 1 (capped at stock).
  void increment(String productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index < 0) return;

    final item = _items[index];
    if (item.quantity < item.stock) {
      _items[index] = item.copyWith(quantity: item.quantity + 1);
      _save();
      notifyListeners();
    }
  }

  /// Decrements quantity by 1 (removes if reaches 0).
  void decrement(String productId) {
    final index = _items.indexWhere((item) => item.productId == productId);
    if (index < 0) return;

    final item = _items[index];
    if (item.quantity <= 1) {
      _items.removeAt(index);
    } else {
      _items[index] = item.copyWith(quantity: item.quantity - 1);
    }
    _save();
    notifyListeners();
  }

  /// Clears the entire cart (called on logout).
  void clear() {
    _items.clear();
    _save();
    notifyListeners();
  }

  /// Loads cart from shared_preferences.
  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_cartPrefsKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonString);
        _items = decoded
            .whereType<Map<String, dynamic>>()
            .map(CartItem.fromJson)
            .toList();
        // Filter out any items with invalid data
        _items = _items.where((item) => item.productId.isNotEmpty && item.quantity > 0).toList();
      }
    } catch (_) {
      // Corrupt or stale JSON - discard silently, start with empty cart
      _items = [];
    }
    notifyListeners();
  }

  /// Saves cart to shared_preferences.
  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(_items.map((item) => item.toJson()).toList());
      await prefs.setString(_cartPrefsKey, jsonString);
    } catch (_) {
      // Persistence failure - cart remains in memory only
    }
  }
}