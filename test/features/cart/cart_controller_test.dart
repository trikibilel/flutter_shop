/// Unit tests for CartController.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/features/cart/cart_item.dart';

void main() {
  group('CartController', () {
    late CartController controller;

    setUp(() {
      // Initialize SharedPreferences with empty values for each test
      SharedPreferences.setMockInitialValues({});
      controller = CartController();
    });

    tearDown(() {
      controller.dispose();
    });

    group('add', () {
      test('adds new product with quantity 1', () {
        final added = controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: 'https://example.com/image.jpg',
          stock: 10,
        );

        expect(added, isTrue);
        expect(controller.items.length, 1);
        expect(controller.items.first.productId, 'prod-1');
        expect(controller.items.first.quantity, 1);
        expect(controller.totalQty, 1);
        expect(controller.totalPrice, 1000);
      });

      test('increments quantity when adding existing product', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        final added = controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        expect(added, isTrue);
        expect(controller.items.length, 1);
        expect(controller.items.first.quantity, 2);
        expect(controller.totalQty, 2);
        expect(controller.totalPrice, 2000);
      });

      test('does not exceed stock cap', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 2,
        );
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 2,
        );

        // Third add should fail (at stock cap)
        final added = controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 2,
        );

        expect(added, isFalse);
        expect(controller.items.first.quantity, 2);
        expect(controller.totalQty, 2);
      });

      test('returns false for out of stock product', () {
        final added = controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 0,
        );

        expect(added, isFalse);
        expect(controller.isEmpty, isTrue);
      });

      test('returns false for negative stock', () {
        final added = controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: -1,
        );

        expect(added, isFalse);
        expect(controller.isEmpty, isTrue);
      });
    });

    group('remove', () {
      test('removes product from cart', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        controller.remove('prod-1');

        expect(controller.isEmpty, isTrue);
        expect(controller.totalQty, 0);
        expect(controller.totalPrice, 0);
      });

      test('does nothing for non-existent product', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        controller.remove('prod-999');

        expect(controller.items.length, 1);
        expect(controller.totalQty, 1);
      });
    });

    group('setQuantity', () {
      test('sets quantity within stock limits', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        controller.setQuantity('prod-1', 5);

        expect(controller.items.first.quantity, 5);
        expect(controller.totalQty, 5);
        expect(controller.totalPrice, 5000);
      });

      test('caps quantity at stock', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 3,
        );

        controller.setQuantity('prod-1', 10);

        expect(controller.items.first.quantity, 3);
        expect(controller.totalQty, 3);
      });

      test('removes item when quantity set to 0', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        controller.setQuantity('prod-1', 0);

        expect(controller.isEmpty, isTrue);
      });

      test('removes item when quantity set to negative', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        controller.setQuantity('prod-1', -1);

        expect(controller.isEmpty, isTrue);
      });
    });

    group('increment', () {
      test('increments quantity by 1', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        controller.increment('prod-1');

        expect(controller.items.first.quantity, 2);
        expect(controller.totalQty, 2);
      });

      test('does not exceed stock cap', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 2,
        );
        controller.increment('prod-1'); // qty = 2

        controller.increment('prod-1'); // should not exceed stock

        expect(controller.items.first.quantity, 2);
      });
    });

    group('decrement', () {
      test('decrements quantity by 1', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );
        controller.increment('prod-1'); // qty = 2

        controller.decrement('prod-1');

        expect(controller.items.first.quantity, 1);
        expect(controller.totalQty, 1);
      });

      test('removes item when quantity reaches 0', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );

        controller.decrement('prod-1');

        expect(controller.isEmpty, isTrue);
      });
    });

    group('clear', () {
      test('clears all items', () {
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: null,
          stock: 10,
        );
        controller.add(
          productId: 'prod-2',
          name: 'Test Mouse',
          brand: 'TestBrand',
          price: 50,
          imageUrl: null,
          stock: 20,
        );

        controller.clear();

        expect(controller.isEmpty, isTrue);
        expect(controller.totalQty, 0);
        expect(controller.totalPrice, 0);
      });
    });

    group('persistence', () {
      test('saves and loads cart from SharedPreferences', () async {
        // Add items
        controller.add(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          imageUrl: 'https://example.com/image.jpg',
          stock: 10,
        );
        controller.add(
          productId: 'prod-2',
          name: 'Test Mouse',
          brand: 'TestBrand',
          price: 50,
          imageUrl: null,
          stock: 20,
        );

        // Create new controller (simulates app restart)
        final newController = CartController();
        // Wait for async load
        await Future.delayed(Duration.zero);

        expect(newController.items.length, 2);
        expect(newController.items[0].productId, 'prod-1');
        expect(newController.items[0].quantity, 1);
        expect(newController.items[1].productId, 'prod-2');
        expect(newController.totalQty, 2);
        expect(newController.totalPrice, 1050);

        newController.dispose();
      });

      test('handles corrupt JSON gracefully', () async {
        // Write corrupt data
        SharedPreferences.setMockInitialValues({
          'flutter_shop_cart': 'not valid json',
        });

        final newController = CartController();
        await Future.delayed(Duration.zero);

        expect(newController.isEmpty, isTrue);

        newController.dispose();
      });

      test('handles stale/invalid item data gracefully', () async {
        // Write data with missing fields
        SharedPreferences.setMockInitialValues({
          'flutter_shop_cart': '[{"productId": "", "name": "Test", "brand": "Brand", "price": 100, "stock": 5, "quantity": 1}]',
        });

        final newController = CartController();
        await Future.delayed(Duration.zero);

        // Item with empty productId should be filtered out
        expect(newController.isEmpty, isTrue);

        newController.dispose();
      });
    });

    group('CartItem', () {
      test('lineTotal calculates price * quantity', () {
        const item = CartItem(
          productId: 'prod-1',
          name: 'Test',
          brand: 'Brand',
          price: 100,
          imageUrl: null,
          stock: 10,
          quantity: 3,
        );

        expect(item.lineTotal, 300);
      });

      test('copyWith creates new instance with replaced fields', () {
        const item = CartItem(
          productId: 'prod-1',
          name: 'Test',
          brand: 'Brand',
          price: 100,
          imageUrl: null,
          stock: 10,
          quantity: 1,
        );

        final updated = item.copyWith(quantity: 5);

        expect(updated.quantity, 5);
        expect(updated.productId, 'prod-1');
        expect(updated.price, 100);
      });

      test('toJson and fromJson round-trip', () {
        const item = CartItem(
          productId: 'prod-1',
          name: 'Test',
          brand: 'Brand',
          price: 100,
          imageUrl: 'https://example.com/image.jpg',
          stock: 10,
          quantity: 2,
        );

        final json = item.toJson();
        final restored = CartItem.fromJson(json);

        expect(restored.productId, item.productId);
        expect(restored.name, item.name);
        expect(restored.brand, item.brand);
        expect(restored.price, item.price);
        expect(restored.imageUrl, item.imageUrl);
        expect(restored.stock, item.stock);
        expect(restored.quantity, item.quantity);
      });

      test('equality works correctly', () {
        const item1 = CartItem(
          productId: 'prod-1',
          name: 'Test',
          brand: 'Brand',
          price: 100,
          imageUrl: null,
          stock: 10,
          quantity: 1,
        );
        const item2 = CartItem(
          productId: 'prod-1',
          name: 'Test',
          brand: 'Brand',
          price: 100,
          imageUrl: null,
          stock: 10,
          quantity: 1,
        );
        const item3 = CartItem(
          productId: 'prod-2',
          name: 'Test',
          brand: 'Brand',
          price: 100,
          imageUrl: null,
          stock: 10,
          quantity: 1,
        );

        expect(item1, equals(item2));
        expect(item1, isNot(equals(item3)));
      });
    });
  });
}