/// Unit tests for the product sort function.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_shop/features/catalog/product_sort.dart'
    show sortProducts, SortMode, sortModeLabel, nextSortMode;
import 'package:flutter_shop/data/models/product.dart' show Product, ProductSpecs;

List<Product> createTestProducts() {
  return [
    Product(
      id: 'p1',
      name: 'MacBook Pro',
      brand: 'Apple',
      category: 'Laptop',
      price: 1999.0,
      imageUrl: 'https://example.com/macbook.jpg',
      stock: 10,
      specs: const ProductSpecs(cpu: 'M2', ram: '16GB', storage: '512GB'),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(1000),
    ),
    Product(
      id: 'p2',
      name: 'XPS 13',
      brand: 'Dell',
      category: 'Laptop',
      price: 1299.0,
      imageUrl: 'https://example.com/xps.jpg',
      stock: 5,
      specs: const ProductSpecs(cpu: 'i7', ram: '16GB', storage: '512GB'),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(2000),
    ),
    Product(
      id: 'p3',
      name: 'ThinkPad X1',
      brand: 'Lenovo',
      category: 'Laptop',
      price: 1499.0,
      imageUrl: 'https://example.com/thinkpad.jpg',
      stock: 20,
      specs: const ProductSpecs(cpu: 'i7', ram: '16GB', storage: '1TB'),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(3000),
    ),
    Product(
      id: 'p4',
      name: 'MacBook Air',
      brand: 'Apple',
      category: 'Laptop',
      price: 1199.0,
      imageUrl: 'https://example.com/air.jpg',
      stock: 0,
      specs: const ProductSpecs(cpu: 'M2', ram: '8GB', storage: '256GB'),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(4000),
    ),
  ];
}

List<Product> createProductsWithEqualPrices() {
  return [
    Product(
      id: 'p1',
      name: 'Product A',
      brand: 'Brand1',
      category: 'Laptop',
      price: 1000.0,
      imageUrl: null,
      stock: 10,
      specs: const ProductSpecs(),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(1000),
    ),
    Product(
      id: 'p2',
      name: 'Product B',
      brand: 'Brand2',
      category: 'Laptop',
      price: 1000.0,
      imageUrl: null,
      stock: 5,
      specs: const ProductSpecs(),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(2000),
    ),
    Product(
      id: 'p3',
      name: 'Product C',
      brand: 'Brand3',
      category: 'Laptop',
      price: 1000.0,
      imageUrl: null,
      stock: 20,
      specs: const ProductSpecs(),
      createdAt: Timestamp.fromMillisecondsSinceEpoch(3000),
    ),
  ];
}

void main() {
  group('SortMode', () {
    test('sortModeLabel returns correct labels', () {
      expect(sortModeLabel(SortMode.newest), 'Newest');
      expect(sortModeLabel(SortMode.priceAsc), 'Price ↑');
      expect(sortModeLabel(SortMode.priceDesc), 'Price ↓');
    });

    test('nextSortMode cycles correctly', () {
      expect(nextSortMode(SortMode.newest), SortMode.priceAsc);
      expect(nextSortMode(SortMode.priceAsc), SortMode.priceDesc);
      expect(nextSortMode(SortMode.priceDesc), SortMode.newest);
    });
  });

  group('sortProducts', () {
    late List<Product> products;

    setUp(() {
      products = createTestProducts();
      // Repository returns createdAt desc (newest first): p4, p3, p2, p1
      // Prices in default order: 1199, 1499, 1299, 1999
    });

    test('NEWEST: returns input order unchanged (createdAt desc)', () {
      final results = sortProducts(products, SortMode.newest);
      expect(results.length, 4);
      // Should preserve input order (createdAt desc)
      expect(results.map((p) => p.id).toList(), ['p1', 'p2', 'p3', 'p4']);
      // Input not mutated
      expect(identical(results, products), isFalse);
    });

    test('PRICE_ASC: sorts by price ascending', () {
      final results = sortProducts(products, SortMode.priceAsc);
      expect(results.length, 4);
      expect(results.map((p) => p.price).toList(), [1199.0, 1299.0, 1499.0, 1999.0]);
      expect(results.map((p) => p.name).toList(), [
        'MacBook Air',
        'XPS 13',
        'ThinkPad X1',
        'MacBook Pro',
      ]);
    });

    test('PRICE_DESC: sorts by price descending', () {
      final results = sortProducts(products, SortMode.priceDesc);
      expect(results.length, 4);
      expect(results.map((p) => p.price).toList(), [1999.0, 1499.0, 1299.0, 1199.0]);
      expect(results.map((p) => p.name).toList(), [
        'MacBook Pro',
        'ThinkPad X1',
        'XPS 13',
        'MacBook Air',
      ]);
    });

    test('STABILITY: equal prices preserve input order', () {
      final equalPriceProducts = createProductsWithEqualPrices();
      // Input order: A, B, C (all price 1000)
      final results = sortProducts(equalPriceProducts, SortMode.priceAsc);
      expect(results.length, 3);
      expect(results.map((p) => p.name).toList(), ['Product A', 'Product B', 'Product C']);

      // Also test descending
      final resultsDesc = sortProducts(equalPriceProducts, SortMode.priceDesc);
      expect(resultsDesc.map((p) => p.name).toList(), ['Product A', 'Product B', 'Product C']);
    });

    test('INPUT_NON_MUTATION: original list is not modified', () {
      final original = List<Product>.from(products);
      sortProducts(products, SortMode.priceAsc);
      expect(products, orderedEquals(original));
      expect(products.first, same(original.first));
    });

    test('COMPOSE_WITH_FILTER: sort after filter works correctly', () {
      // Simulate filtered list: only MacBooks (p1=1999, p4=1199)
      final filtered = [products[0], products[3]]; // MacBook Pro, MacBook Air
      // In default order (createdAt desc): p1, p4 -> prices 1999, 1199

      final results = sortProducts(filtered, SortMode.priceAsc);
      expect(results.length, 2);
      expect(results.map((p) => p.price).toList(), [1199.0, 1999.0]);
      expect(results.map((p) => p.name).toList(), ['MacBook Air', 'MacBook Pro']);
    });

    test('EMPTY_LIST: returns empty list', () {
      final results = sortProducts(<Product>[], SortMode.priceAsc);
      expect(results, isEmpty);
    });

    test('SINGLE_PRODUCT: returns single product unchanged', () {
      final single = [products[0]];
      final results = sortProducts(single, SortMode.priceAsc);
      expect(results.length, 1);
      expect(results.first.id, 'p1');
    });
  });
}