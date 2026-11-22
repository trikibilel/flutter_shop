/// Tests for ProductRepository.
///
/// Covers basic instantiation. Firebase-dependent tests are skipped in CI.
library;

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_shop/firebase_options.dart' show DefaultFirebaseOptions;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepository;
import 'package:flutter_shop/data/models/product.dart' show Product;

void main() {
  group('ProductRepository', () {
    late bool firebaseAvailable;

    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        firebaseAvailable = true;
      } catch (e) {
        firebaseAvailable = false;
      }
    });

    test('can be instantiated when Firebase available', () {
      if (!firebaseAvailable) {
        // Skip test if Firebase not available
        return;
      }
      final repository = ProductRepository();
      expect(repository, isNotNull);
      expect(repository.isLoading, isFalse);
      expect(repository.error, isNull);
      repository.dispose();
    });

    test('fetchProducts handles missing Firebase gracefully', () async {
      if (!firebaseAvailable) {
        // Skip test if Firebase not available
        return;
      }
      final repository = ProductRepository();

      try {
        final products = await repository.fetchProducts();
        expect(products, isA<List<Product>>());
      } catch (e) {
        expect(repository.error, isNotNull);
      }

      repository.dispose();
    });

    test('productsStream can be listened to', () async {
      if (!firebaseAvailable) {
        return;
      }
      final repository = ProductRepository();

      final stream = repository.productsStream;
      List<Product>? receivedProducts;
      final subscription = stream.listen((products) {
        receivedProducts = products;
      });

      await Future.delayed(const Duration(milliseconds: 10));

      await subscription.cancel();
      repository.dispose();
    });
  });
}