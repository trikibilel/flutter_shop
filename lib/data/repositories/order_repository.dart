/// Order repository for the Computer Shop app.
///
/// Handles writing orders to Firestore.
library;

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore, Query, Timestamp;
import 'package:flutter/foundation.dart' show ChangeNotifier;

import '../models/order.dart' show Order, OrderItem, OrderStatus;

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

/// Result of an order status update operation.
sealed class OrderStatusUpdateResult {
  const OrderStatusUpdateResult();
}

/// Success with the updated order.
class OrderStatusUpdateSuccess extends OrderStatusUpdateResult {
  /// Creates an [OrderStatusUpdateSuccess].
  const OrderStatusUpdateSuccess(this.order);

  /// The updated order.
  final Order order;
}

/// Failure with a human-readable message.
class OrderStatusUpdateFailure extends OrderStatusUpdateResult {
  /// Creates an [OrderStatusUpdateFailure].
  const OrderStatusUpdateFailure(this.message);

  /// Human-readable error message.
  final String message;
}

/// Interface for order repository implementations.
abstract interface class OrderRepositoryInterface extends ChangeNotifier {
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

  /// Gets all orders (admin only).
  Future<List<Order>> getAllOrders();

  /// Gets orders filtered by status (admin only).
  Future<List<Order>> getOrdersByStatus(OrderStatus? status);

  /// Updates the status of an order.
  ///
  /// Only valid transitions are allowed:
  /// - pending → shipped, cancelled
  /// - shipped → delivered
  /// - delivered → (none, terminal)
  /// - cancelled → (none, terminal)
  ///
  /// Returns [OrderStatusUpdateSuccess] with the updated order on success,
  /// or [OrderStatusUpdateFailure] with a human-readable message on failure.
  Future<OrderStatusUpdateResult> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  });

  /// Checks if the given order belongs to the given user.
  ///
  /// Lightweight check that queries a single document.
  /// Returns true if the order exists and userId matches, false otherwise.
  Future<bool> isOrderOwner(String orderId, String userId);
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

  @override
  Future<List<Order>> getAllOrders() async {
    try {
      final snapshot = await _firestore
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => Order.fromFirestore(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<List<Order>> getOrdersByStatus(OrderStatus? status) async {
    try {
      Query query = _firestore
          .collection('orders')
          .orderBy('createdAt', descending: true);

      if (status != null) {
        query = query.where('status', isEqualTo: status.value);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => Order.fromFirestore(doc.id, doc.data() as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<OrderStatusUpdateResult> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  }) async {
    _error = null;

    // Validate transition
    final validationError = _validateTransition(newStatus);
    if (validationError != null) {
      _error = validationError;
      notifyListeners();
      return OrderStatusUpdateFailure(_error!);
    }

    try {
      // Get current order
      final docRef = _firestore.collection('orders').doc(orderId);
      final docSnapshot = await docRef.get();

      if (!docSnapshot.exists) {
        _error = 'Order not found';
        notifyListeners();
        return OrderStatusUpdateFailure(_error!);
      }

      final currentOrder = Order.fromFirestore(docSnapshot.id, docSnapshot.data()!);
      final currentStatus = currentOrder.status;

      // Validate transition is allowed
      if (!_isValidTransition(currentStatus, newStatus)) {
        _error = 'Invalid status transition from ${currentStatus.value} to ${newStatus.value}';
        notifyListeners();
        return OrderStatusUpdateFailure(_error!);
      }

      // Update order status and updatedAt
      final updatedOrder = Order(
        id: currentOrder.id,
        userId: currentOrder.userId,
        userEmail: currentOrder.userEmail,
        items: currentOrder.items,
        total: currentOrder.total,
        status: newStatus,
        createdAt: currentOrder.createdAt,
        updatedAt: Timestamp.now(),
      );

      await docRef.update(updatedOrder.toFirestore());

      notifyListeners();
      return OrderStatusUpdateSuccess(updatedOrder);
    } on Exception {
      _error = 'Failed to update order status. Please try again.';
      notifyListeners();
      return OrderStatusUpdateFailure(_error!);
    }
  }

  /// Validates if a status transition is allowed.
  bool _isValidTransition(OrderStatus current, OrderStatus next) {
    // No transition if same status
    if (current == next) return false;

    // Terminal statuses cannot transition
    if (current == OrderStatus.delivered || current == OrderStatus.cancelled) {
      return false;
    }

    // Valid transitions
    if (current == OrderStatus.pending) {
      return next == OrderStatus.shipped || next == OrderStatus.cancelled;
    }
    if (current == OrderStatus.shipped) {
      return next == OrderStatus.delivered;
    }

    return false;
  }

  /// Returns list of valid next statuses for a given current status.
  List<OrderStatus> getValidNextStatuses(OrderStatus current) {
    if (current == OrderStatus.pending) {
      return [OrderStatus.shipped, OrderStatus.cancelled];
    }
    if (current == OrderStatus.shipped) {
      return [OrderStatus.delivered];
    }
    return [];
  }

  /// Validates the new status is a valid OrderStatus.
  String? _validateTransition(OrderStatus newStatus) {
    // All OrderStatus enum values are valid by definition
    return null;
  }

  @override
  Future<bool> isOrderOwner(String orderId, String userId) async {
    try {
      final docRef = _firestore.collection('orders').doc(orderId);
      final docSnapshot = await docRef.get();

      if (!docSnapshot.exists) {
        return false;
      }

      final data = docSnapshot.data()!;
      final orderUserId = data['userId'] as String?;
      return orderUserId == userId;
    } catch (_) {
      // Fail closed - if we can't verify, assume not owner
      return false;
    }
  }
}