/// Order models for the Computer Shop app.
///
/// Represents an order placed by a user, with item snapshots from the cart.
library;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// An item in an order — snapshot of product data at time of order.
class OrderItem {
  /// Creates an [OrderItem].
  const OrderItem({
    required this.productId,
    required this.name,
    required this.brand,
    required this.price,
    required this.quantity,
  });

  /// The product ID at time of order.
  final String productId;

  /// Product name at time of order.
  final String name;

  /// Product brand at time of order.
  final String brand;

  /// Unit price at time of order (snapshotted, not re-read).
  final num price;

  /// Quantity ordered.
  final int quantity;

  /// Line total (price * quantity).
  num get lineTotal => price * quantity;

  /// Creates an [OrderItem] from a Firestore document map.
  factory OrderItem.fromFirestore(Map<String, dynamic> data) {
    return OrderItem(
      productId: data['productId'] as String,
      name: data['name'] as String,
      brand: data['brand'] as String,
      price: data['price'] as num,
      quantity: data['qty'] as int,
    );
  }

  /// Converts to a map for Firestore.
  Map<String, dynamic> toFirestore() {
    return {
      'productId': productId,
      'name': name,
      'brand': brand,
      'price': price,
      'qty': quantity,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderItem &&
          runtimeType == other.runtimeType &&
          productId == other.productId &&
          name == other.name &&
          brand == other.brand &&
          price == other.price &&
          quantity == other.quantity;

  @override
  int get hashCode =>
      productId.hashCode ^
      name.hashCode ^
      brand.hashCode ^
      price.hashCode ^
      quantity.hashCode;

  @override
  String toString() =>
      'OrderItem(productId: $productId, name: $name, brand: $brand, price: $price, quantity: $quantity)';
}

/// Order status enum.
enum OrderStatus {
  /// Order placed, awaiting fulfillment.
  pending('pending'),

  /// Order shipped.
  shipped('shipped'),

  /// Order delivered.
  delivered('delivered'),

  /// Order cancelled.
  cancelled('cancelled');

  const OrderStatus(this.value);

  /// The string value stored in Firestore.
  final String value;

  /// Creates an [OrderStatus] from a Firestore string.
  static OrderStatus fromString(String value) {
    return OrderStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => OrderStatus.pending,
    );
  }
}

/// An order placed by a user.
class Order {
  /// Creates an [Order].
  const Order({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.items,
    required this.total,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The order document ID.
  final String id;

  /// The user who placed the order.
  final String userId;

  /// The user's email at time of order.
  final String userEmail;

  /// Snapshot of cart items at time of order.
  final List<OrderItem> items;

  /// Order total (sum of line totals).
  final num total;

  /// Current order status.
  final OrderStatus status;

  /// When the order was created.
  final Timestamp createdAt;

  /// When the order was last updated.
  final Timestamp updatedAt;

  /// Item count across all lines.
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  /// Creates an [Order] from a Firestore document.
  factory Order.fromFirestore(String id, Map<String, dynamic> data) {
    final itemsData = data['items'] as List<dynamic>? ?? [];
    return Order(
      id: id,
      userId: data['userId'] as String,
      userEmail: data['userEmail'] as String,
      items: itemsData
          .whereType<Map<String, dynamic>>()
          .map(OrderItem.fromFirestore)
          .toList(),
      total: data['total'] as num,
      status: OrderStatus.fromString(data['status'] as String? ?? 'pending'),
      createdAt: data['createdAt'] as Timestamp,
      updatedAt: data['updatedAt'] as Timestamp,
    );
  }

  /// Creates a new [Order] for writing to Firestore (generates ID server-side).
  factory Order.create({
    required String userId,
    required String userEmail,
    required List<OrderItem> items,
    required num total,
  }) {
    final now = Timestamp.now();
    return Order(
      id: '', // Will be set by Firestore on write
      userId: userId,
      userEmail: userEmail,
      items: items,
      total: total,
      status: OrderStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Converts to a map for Firestore (excludes empty ID for create).
  Map<String, dynamic> toFirestore() {
    final map = <String, dynamic>{
      'userId': userId,
      'userEmail': userEmail,
      'items': items.map((item) => item.toFirestore()).toList(),
      'total': total,
      'status': status.value,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
    // Don't include ID for create (Firestore generates it)
    if (id.isNotEmpty) {
      map['id'] = id;
    }
    return map;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Order &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          userId == other.userId &&
          userEmail == other.userEmail &&
          items == other.items &&
          total == other.total &&
          status == other.status &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      userId.hashCode ^
      userEmail.hashCode ^
      items.hashCode ^
      total.hashCode ^
      status.hashCode ^
      createdAt.hashCode ^
      updatedAt.hashCode;

  @override
  String toString() =>
      'Order(id: $id, userId: $userId, userEmail: $userEmail, items: $items, total: $total, status: $status, createdAt: $createdAt, updatedAt: $updatedAt)';
}