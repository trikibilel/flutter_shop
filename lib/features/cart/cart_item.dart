/// Cart item model for the Computer Shop app.
///
/// Represents a product line in the local cart with a snapshot of product
/// fields at the time of addition. This ensures order prices are snapshotted
/// (architecture D5) and the cart works offline.
library;

import 'package:flutter/foundation.dart' show immutable;

/// A line item in the shopping cart.
@immutable
class CartItem {
  /// Creates a [CartItem].
  const CartItem({
    required this.productId,
    required this.name,
    required this.brand,
    required this.price,
    required this.imageUrl,
    required this.stock,
    required this.quantity,
  });

  /// The product's document ID.
  final String productId;

  /// The product's name.
  final String name;

  /// The product's brand.
  final String brand;

  /// The product's price in TND (snapshot at add time).
  final num price;

  /// The product's image URL (nullable).
  final String? imageUrl;

  /// The product's stock at add time (used for UI cap).
  final int stock;

  /// Current quantity in cart (1..stock).
  final int quantity;

  /// Line total = price * quantity.
  num get lineTotal => price * quantity;

  /// Creates a copy with the given fields replaced.
  CartItem copyWith({
    String? productId,
    String? name,
    String? brand,
    num? price,
    String? imageUrl,
    int? stock,
    int? quantity,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      stock: stock ?? this.stock,
      quantity: quantity ?? this.quantity,
    );
  }

  /// Converts to JSON for persistence.
  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'brand': brand,
      'price': price,
      'imageUrl': imageUrl,
      'stock': stock,
      'quantity': quantity,
    };
  }

  /// Creates a [CartItem] from JSON.
  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      productId: json['productId'] as String,
      name: json['name'] as String,
      brand: json['brand'] as String,
      price: json['price'] as num,
      imageUrl: json['imageUrl'] as String?,
      stock: json['stock'] as int,
      quantity: json['quantity'] as int,
    );
  }

  @override
  String toString() {
    return 'CartItem(productId: $productId, name: $name, price: $price, qty: $quantity, stock: $stock)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CartItem &&
        other.productId == productId &&
        other.name == name &&
        other.brand == brand &&
        other.price == price &&
        other.imageUrl == imageUrl &&
        other.stock == stock &&
        other.quantity == quantity;
  }

  @override
  int get hashCode {
    return Object.hash(productId, name, brand, price, imageUrl, stock, quantity);
  }
}