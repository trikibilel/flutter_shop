/// Order repository for the Computer Shop app.
///
/// Handles writing orders to Firestore.
library;

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore;
import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../../../../lib/data/models/order.dart' show Order, OrderItem;

/// Result of an order write operation.
sealed class OrderResult {
  const OrderResult();
}

/// Success with the created order ID.
class OrderSuccess extends OrderResult {
  /// Creates an [OrderSuccess].
  const OrderSuccess(this.orderId);

  /// The Firestore document ID of the created order.
  final String orderId;
}

/// Failure with a human-readable message.
class OrderFailure extends OrderResult {
  /// Creates an [OrderFailure].
  const OrderFailure(this.message);

  /// Human-readable error message.
  final String message;
}

/// Interface for order repository implementations.
abstract interface class OrderRepositoryInterface {
  /// Places a new order.
  ///
  /// Returns [OrderSuccess] with the order ID on success,
  /// or [OrderFailure] with a human-readable message on failure.
  Future<OrderResult> placeOrder({
    required String userId,
    required String userEmail,
    required List<OrderItem> items,
    required num total,
  });

  /// Gets the current user's orders.
  Future<List<Order>> getUserOrders(String userId);
}

/// Repository for order operations.
class OrderRepository extends ChangeNotifier implements OrderRepositoryInterface {
  /// Creates an [OrderRepository].
  OrderRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Error message from the last failed operation.
  String? _error;
  String? get error => _error;

  @override
  Future<OrderResult> placeOrder({
    required String userId,
    required String userEmail,
    required List<OrderItem> items,
    required num total,
  }) async {
    _error = null;

    if (items.isEmpty) {
      _error = 'Cannot place order with empty cart';
      notifyListeners();
      return OrderFailure(_error!);
    }

    try {
      final order = Order.create(
        userId: userId,
        userEmail: userEmail,
        items: items,
        total: total,
      );

      // Write order to Firestore
      final docRef = await _firestore.collection('orders').add(order.toFirestore());

      // Order written successfully
      notifyListeners();
      return OrderSuccess(docRef.id);
    } on Exception {
      _error = 'Failed to place order. Please try again.';
      notifyListeners();
      return OrderFailure(_error!);
    }
  }

  @override
  Future<List<Order>> getUserOrders(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Order.fromFirestore(doc.id, doc.data()))
          .toList();
    } catch (_) {
      return [];
    }
  }
}