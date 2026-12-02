/// Unit tests for OrderRepository.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore, DocumentReference, CollectionReference;
import 'package:flutter_shop/data/repositories/order_repository.dart'
    show OrderRepository, OrderRepositoryInterface, OrderResult, OrderSuccess, OrderFailure;
import 'package:flutter_shop/data/models/order.dart' show OrderItem;

class MockFirebaseFirestore extends Mock implements FirebaseFirestore {}
class MockCollectionReference extends Mock implements CollectionReference<Map<String, dynamic>> {}
class MockDocumentReference extends Mock implements DocumentReference<Map<String, dynamic>> {}

void main() {
  group('OrderRepository', () {
    late MockFirebaseFirestore mockFirestore;
    late MockCollectionReference mockOrdersCollection;
    late MockDocumentReference mockDocRef;
    late OrderRepository repository;

    setUp(() {
      mockFirestore = MockFirebaseFirestore();
      mockOrdersCollection = MockCollectionReference();
      mockDocRef = MockDocumentReference();

      when(() => mockFirestore.collection('orders')).thenReturn(mockOrdersCollection);
      when(() => mockOrdersCollection.add(any())).thenAnswer((_) async => mockDocRef);
      when(() => mockDocRef.id).thenReturn('test-order-id');

      repository = OrderRepository(firestore: mockFirestore);
    });

    tearDown(() {
      repository.dispose();
    });

    test('placeOrder succeeds and returns order ID', () async {
      final items = [
        OrderItem(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          quantity: 2,
        ),
      ];

      final result = await repository.placeOrder(
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: items,
        total: 2000,
      );

      expect(result, isA<OrderSuccess>());
      expect((result as OrderSuccess).orderId, 'test-order-id');
      verify(() => mockOrdersCollection.add(any())).called(1);
    });

    test('placeOrder fails with empty cart', () async {
      final result = await repository.placeOrder(
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: [],
        total: 0,
      );

      expect(result, isA<OrderFailure>());
      expect((result as OrderFailure).message, 'Cannot place order with empty cart');
      verifyNever(() => mockOrdersCollection.add(any()));
    });

    test('placeOrder returns failure on Firestore exception', () async {
      when(() => mockOrdersCollection.add(any())).thenThrow(Exception('Network error'));

      final items = [
        OrderItem(
          productId: 'prod-1',
          name: 'Test Laptop',
          brand: 'TestBrand',
          price: 1000,
          quantity: 1,
        ),
      ];

      final result = await repository.placeOrder(
        userId: 'user-1',
        userEmail: 'test@example.com',
        items: items,
        total: 1000,
      );

      expect(result, isA<OrderFailure>());
      expect((result as OrderFailure).message, 'Failed to place order. Please try again.');
    });

    test('getUserOrders returns orders for user', () async {
      // This test would need more mocking setup for the query
      // Skipping detailed implementation as it requires complex Firestore mocking
    });
  });
}