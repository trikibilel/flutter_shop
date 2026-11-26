/// Unit tests for the CompareController.
///
/// Covers add, replace, clear, max 2 products, no duplicates.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/features/compare/compare_controller.dart';

void main() {
  group('CompareController', () {
    test('starts empty', () {
      final controller = CompareController();
      expect(controller.isEmpty, isTrue);
      expect(controller.count, 0);
      expect(controller.isFull, isFalse);
      controller.dispose();
    });

    test('adds first product', () {
      final controller = CompareController();
      final result = controller.add('product-0');
      expect(result, isTrue);
      expect(controller.count, 1);
      expect(controller.productIds, ['product-0']);
      expect(controller.hasProductAt(0), isTrue);
      expect(controller.hasProductAt(1), isFalse);
      controller.dispose();
    });

    test('adds second product', () {
      final controller = CompareController();
      controller.add('product-0');
      final result = controller.add('product-1');
      expect(result, isTrue);
      expect(controller.count, 2);
      expect(controller.productIds, ['product-0', 'product-1']);
      expect(controller.isFull, isTrue);
      controller.dispose();
    });

    test('rejects third product when full', () {
      final controller = CompareController();
      controller.add('product-0');
      controller.add('product-1');
      final result = controller.add('product-2');
      expect(result, isFalse);
      expect(controller.count, 2);
      expect(controller.productIds, ['product-0', 'product-1']);
      controller.dispose();
    });

    test('rejects duplicate product', () {
      final controller = CompareController();
      controller.add('product-0');
      final result = controller.add('product-0');
      expect(result, isFalse);
      expect(controller.count, 1);
      expect(controller.productIds, ['product-0']);
      controller.dispose();
    });

    test('contains returns true for added product', () {
      final controller = CompareController();
      controller.add('product-0');
      expect(controller.contains('product-0'), isTrue);
      expect(controller.contains('product-1'), isFalse);
      controller.dispose();
    });

    test('replace updates slot with new product', () {
      final controller = CompareController();
      controller.add('product-0');
      controller.add('product-1');
      final result = controller.replace(0, 'product-2');
      expect(result, isTrue);
      expect(controller.productIds, ['product-2', 'product-1']);
      controller.dispose();
    });

    test('replace rejects duplicate product', () {
      final controller = CompareController();
      controller.add('product-0');
      controller.add('product-1');
      final result = controller.replace(0, 'product-1');
      expect(result, isFalse);
      expect(controller.productIds, ['product-0', 'product-1']);
      controller.dispose();
    });

    test('replace rejects invalid slot index', () {
      final controller = CompareController();
      controller.add('product-0');
      final result1 = controller.replace(-1, 'product-1');
      final result2 = controller.replace(2, 'product-1');
      final result3 = controller.replace(1, 'product-1'); // slot 1 doesn't exist
      expect(result1, isFalse);
      expect(result2, isFalse);
      expect(result3, isFalse);
      controller.dispose();
    });

    test('clear removes product from slot', () {
      final controller = CompareController();
      controller.add('product-0');
      controller.add('product-1');
      controller.clear(0);
      expect(controller.count, 1);
      expect(controller.productIds, ['product-1']);
      expect(controller.hasProductAt(0), isTrue);
      expect(controller.hasProductAt(1), isFalse);
      controller.dispose();
    });

    test('clear on empty slot does nothing', () {
      final controller = CompareController();
      controller.clear(0); // empty
      expect(controller.count, 0);
      controller.dispose();
    });

    test('clearAll removes all products', () {
      final controller = CompareController();
      controller.add('product-0');
      controller.add('product-1');
      controller.clearAll();
      expect(controller.isEmpty, isTrue);
      expect(controller.count, 0);
      controller.dispose();
    });

    test('initialProductIds populates controller', () {
      final controller = CompareController(
        initialProductIds: ['product-0', 'product-1'],
      );
      expect(controller.count, 2);
      expect(controller.productIds, ['product-0', 'product-1']);
      controller.dispose();
    });

    test('initialProductIds limits to 2', () {
      final controller = CompareController(
        initialProductIds: ['product-0', 'product-1', 'product-2'],
      );
      expect(controller.count, 2);
      expect(controller.productIds, ['product-0', 'product-1']);
      controller.dispose();
    });

    test('initialProductIds removes duplicates', () {
      final controller = CompareController(
        initialProductIds: ['product-0', 'product-0', 'product-1'],
      );
      expect(controller.count, 2);
      expect(controller.productIds, ['product-0', 'product-1']);
      controller.dispose();
    });

    test('productIdAt returns correct ID', () {
      final controller = CompareController();
      controller.add('product-0');
      controller.add('product-1');
      expect(controller.productIdAt(0), 'product-0');
      expect(controller.productIdAt(1), 'product-1');
      expect(controller.productIdAt(2), isNull);
      controller.dispose();
    });
  });
}