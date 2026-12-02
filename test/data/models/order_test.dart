/// Unit tests for Order and OrderItem models.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/data/models/order.dart' show Order, OrderItem, OrderStatus;
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

void main() {
  group('OrderItem', () {
    test('lineTotal calculates price * quantity', () {
      const item = OrderItem(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        quantity: 3,
      );

      expect(item.lineTotal, 3000);
    });

    test('toFirestore and fromFirestore round-trip', () {
      const item = OrderItem(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        quantity: 2,
      );

      final json = item.toFirestore();
      final restored = OrderItem.fromFirestore(json);

      expect(restored.productId, item.productId);
      expect(restored.name, item.name);
      expect(restored.brand, item.brand);
      expect(restored.price, item.price);
      expect(restored.quantity, item.quantity);
    });

    test('equality works correctly', () {
      const item1 = OrderItem(
        productId: 'prod-1',
        name: 'Test',
        brand: 'Brand',
        price: 100,
        quantity: 1,
      );
      const item2 = OrderItem(
        productId: 'prod-1',
        name: 'Test',
        brand: 'Brand',
        price: 100,
        quantity: 1,
      );
      const item3 = OrderItem(
        productId: 'prod-2',
        name: 'Test',
        brand: 'Brand',
        price: 100,
        quantity: 1,
      );

      expect(item1, equals(item2));
      expect(item1, isNot(equals(item3)));
    });
  });

  group('OrderStatus', () {
    test('fromString parses known values', () {
      expect(OrderStatus.fromString('pending'), OrderStatus.pending);
      expect(OrderStatus.fromString('shipped'), OrderStatus.shipped);
      expect(OrderStatus.fromString('delivered'), OrderStatus.delivered);
      expect(OrderStatus.fromString('cancelled'), OrderStatus.cancelled);
    });

    test('fromString defaults to pending for unknown values', () {
      expect(OrderStatus.fromString('unknown'), OrderStatus.pending);
      expect(OrderStatus.fromString(''), OrderStatus.pending);
    });
  });

  group('Order', () {
    late Timestamp testTimestamp;

    setUp(() {
      testTimestamp = Timestamp.fromMillisecondsSinceEpoch(1000000000000);
    });

    test('fromFirestore parses all fields correctly', () {
      final data = {
        'userId': 'user-1',
        'userEmail': 'test@example.com',
        'items': [
          {
            'productId': 'prod-1',
            'name': 'Test Laptop',
            'brand': 'TestBrand',
            'price': 1000,
            'qty': 2,
          },
          {
            'productId': 'prod-2',
            'name': 'Test Mouse',
            'brand': 'TestBrand',
            'price': 50,
            'qty': 1,
          },
        ],
        'total': 2050,
        'status': 'shipped',
        'createdAt': testTimestamp,
        'updatedAt': testTimestamp,
      };

      final order = Order.fromFirestore('order-123', data);

      expect(order.id, 'order-123');
      expect(order.userId, 'user-1');
      expect(order.userEmail, 'test@example.com');
      expect(order.items.length, 2);
      expect(order.items[0].productId, 'prod-1');
      expect(order.items[0].quantity, 2);
      expect(order.items[1].productId, 'prod-2');
      expect(order.items[1].quantity, 1);
      expect(order.total, 2050);
      expect(order.status, OrderStatus.shipped);
      expect(order.createdAt, testTimestamp);
      expect(order.updatedAt, testTimestamp);
    });

    test('fromFirestore handles missing items gracefully', () {
      final data = {
        'userId': 'user-1',
        'userEmail': 'test@example.com',
        'items': null,
        'total': 0,
        'status': 'pending',
        'createdAt': testTimestamp,
        'updatedAt': testTimestamp,
      };

      final order = Order.fromFirestore('order-123', data);

      expect(order.items, isEmpty);
      expect(order.total, 0);
    });

    test('fromFirestore handles missing status gracefully', () {
      final data = {
        'userId': 'user-1',
        'userEmail': 'test@example.com',
        'items': [],
        'total': 0,
        'createdAt': testTimestamp,
        'updatedAt': testTimestamp,
      };

      final order = Order.fromFirestore('order-123', data);

      expect(order.status, OrderStatus.pending);
    });

    test('create factory creates order with pending status and current timestamp', () {
      final order = Order.create(
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: const [],
        total: 0,
      );

      expect(order.userId, 'user-1');
      expect(order.userEmail, 'test@example.com');
      expect(order.items, isEmpty);
      expect(order.total, 0);
      expect(order.status, OrderStatus.pending);
      expect(order.id, '');
      expect(order.createdAt, isNotNull);
      expect(order.updatedAt, isNotNull);
    });

    test('toFirestore includes all fields except empty id', () {
      final order = Order(
        id: 'order-123',
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: const [
          OrderItem(
            productId: 'prod-1',
            name: 'Test',
            brand: 'Brand',
            price: 100,
            quantity: 1,
          ),
        ],
        total: 100,
        status: OrderStatus.pending,
        createdAt: testTimestamp,
        updatedAt: testTimestamp,
      );

      final json = order.toFirestore();

      expect(json['id'], 'order-123');
      expect(json['userId'], 'user-1');
      expect(json['userEmail'], 'test@example.com');
      expect(json['items'], isA<List>());
      expect(json['total'], 100);
      expect(json['status'], 'pending');
      expect(json['createdAt'], testTimestamp);
      expect(json['updatedAt'], testTimestamp);
    });

    test('toFirestore excludes empty id for create', () {
      final order = Order.create(
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: const [],
        total: 0,
      );

      final json = order.toFirestore();

      expect(json.containsKey('id'), isFalse);
    });

    test('itemCount sums quantities', () {
      final order = Order(
        id: 'order-1',
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: const [
          OrderItem(productId: 'p1', name: 'A', brand: 'B', price: 10, quantity: 2),
          OrderItem(productId: 'p2', name: 'C', brand: 'D', price: 20, quantity: 3),
        ],
        total: 80,
        status: OrderStatus.pending,
        createdAt: testTimestamp,
        updatedAt: testTimestamp,
      );

      expect(order.itemCount, 5);
    });

    test('equality works correctly', () {
      final order1 = Order(
        id: 'order-1',
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: const [],
        total: 0,
        status: OrderStatus.pending,
        createdAt: testTimestamp,
        updatedAt: testTimestamp,
      );
      final order2 = Order(
        id: 'order-1',
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: const [],
        total: 0,
        status: OrderStatus.pending,
        createdAt: testTimestamp,
        updatedAt: testTimestamp,
      );
      final order3 = Order(
        id: 'order-2',
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: const [],
        total: 0,
        status: OrderStatus.pending,
        createdAt: testTimestamp,
        updatedAt: testTimestamp,
      );

      expect(order1, equals(order2));
      expect(order1, isNot(equals(order3)));
    });
  });
}