/// Unit tests for the product search filter function.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_shop/features/catalog/product_search.dart' show filterProducts;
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
      createdAt: Timestamp.now(),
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
      createdAt: Timestamp.now(),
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
      createdAt: Timestamp.now(),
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
      createdAt: Timestamp.now(),
    ),
  ];
}

void main() {
  group('filterProducts', () {
    late List<Product> products;

    setUp(() {
      products = createTestProducts();
    });

    test('HAPPY_PATH: filters by name substring (case-insensitive)', () {
      final results = filterProducts(products, 'mac');
      expect(results.length, 2);
      expect(results.map((p) => p.name).toSet(), {'MacBook Pro', 'MacBook Air'});
    });

    test('BRAND_MATCH: filters by brand substring (case-insensitive)', () {
      final results = filterProducts(products, 'dell');
      expect(results.length, 1);
      expect(results.first.name, 'XPS 13');
      expect(results.first.brand, 'Dell');
    });

    test('WHITESPACE_ONLY: empty/whitespace query returns all products unchanged', () {
      final results = filterProducts(products, '   ');
      expect(results.length, 4);
      // Empty/whitespace returns input unchanged (same instance)
      expect(identical(results, products), isTrue);
    });

    test('EMPTY_QUERY: empty string returns all products unchanged', () {
      final results = filterProducts(products, '');
      expect(results.length, 4);
      expect(identical(results, products), isTrue);
    });

    test('NO_RESULTS: query with no matches returns empty list', () {
      final results = filterProducts(products, 'zzz');
      expect(results, isEmpty);
    });

    test('CASE_INSENSITIVE: matching works regardless of case', () {
      final resultsLower = filterProducts(products, 'macbook');
      final resultsUpper = filterProducts(products, 'MACBOOK');
      final resultsMixed = filterProducts(products, 'MacBook');
      expect(resultsLower.length, 2);
      expect(resultsUpper.length, 2);
      expect(resultsMixed.length, 2);
    });

    test('PARTIAL_MATCH: substring match works within words', () {
      final results = filterProducts(products, 'pro');
      expect(results.length, 1);
      expect(results.first.name, 'MacBook Pro');
    });

    test('INPUT_NON_MUTATION: original list is not modified', () {
      final original = List<Product>.from(products);
      filterProducts(products, 'mac');
      expect(products, orderedEquals(original));
      expect(products.first, same(original.first));
    });

    test('INPUT_NON_MUTATION_WITH_WHITESPACE: original list not modified with trimmed query', () {
      final original = List<Product>.from(products);
      filterProducts(products, '  mac  ');
      expect(products, orderedEquals(original));
      expect(products.first, same(original.first));
    });

    test('TRIMMED_QUERY: whitespace around a real term is ignored', () {
      final results = filterProducts(products, '  mac  ');
      expect(results.map((p) => p.name).toSet(), {'MacBook Pro', 'MacBook Air'});
    });

    test('MULTIPLE_MATCHES: both name and brand can match', () {
      final productsWithMatch = [
        ...products,
        Product(
          id: 'p5',
          name: 'Dell Inspiron',
          brand: 'Dell',
          category: 'Laptop',
          price: 599.0,
          imageUrl: null,
          stock: 15,
          specs: const ProductSpecs(),
          createdAt: Timestamp.now(),
        ),
      ];
      final results = filterProducts(productsWithMatch, 'dell');
      expect(results.length, 2);
      expect(results.map((p) => p.name).toSet(), {'XPS 13', 'Dell Inspiron'});
    });
  });
}
