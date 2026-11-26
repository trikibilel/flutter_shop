/// Product repository for the Computer Shop app.
///
/// Fetches products from Firestore once and caches them in memory.
/// Search and sort operations work on the cached list.
library;

import 'dart:async' show StreamController;

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore, QuerySnapshot;
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:flutter_shop/data/models/product.dart' show Product;

/// Interface for product repository implementations.
abstract interface class ProductRepositoryInterface {
  /// Stream of product list changes.
  /// Emits the cached list on subscription, then updates when data changes.
  Stream<List<Product>> get productsStream;

  /// Whether a fetch is currently in progress.
  bool get isLoading;

  /// Error message from the last failed fetch, or null if none.
  String? get error;

  /// Fetches products from Firestore (or returns cached list).
  Future<List<Product>> fetchProducts();

  /// Forces a re-fetch from Firestore, ignoring cache.
  Future<List<Product>> refreshProducts();

  /// Adds a new product to Firestore.
  Future<void> addProduct(Product product);

  /// Updates an existing product in Firestore.
  Future<void> updateProduct(Product product);

  /// Deletes a product from Firestore by ID.
  Future<void> deleteProduct(String productId);
}

/// Repository for product operations with in-memory caching.
class ProductRepository extends ChangeNotifier implements ProductRepositoryInterface {
  /// Creates a [ProductRepository].
  ProductRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  List<Product>? _cachedProducts;
  bool _isLoading = false;
  String? _error;

  /// Stream controller for product list changes.
  final _streamController = StreamController<List<Product>>.broadcast();

  @override
  Stream<List<Product>> get productsStream {
    // Emit cached list immediately on subscription
    if (_cachedProducts != null) {
      _streamController.add(_cachedProducts!);
    }
    return _streamController.stream;
  }

  @override
  bool get isLoading => _isLoading;

  @override
  String? get error => _error;

  @override
  Future<List<Product>> fetchProducts() async {
    // Return cached products if available
    if (_cachedProducts != null) {
      return _cachedProducts!;
    }

    // Fetch from Firestore
    return _fetchFromFirestore();
  }

  @override
  Future<List<Product>> refreshProducts() async {
    _cachedProducts = null;
    _error = null;
    return _fetchFromFirestore();
  }

  Future<List<Product>> _fetchFromFirestore() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('products')
          .orderBy('createdAt', descending: true)
          .get();

      final products = snapshot.docs
          .map((doc) => Product.fromFirestore(doc.id, doc.data() as Map<String, dynamic>))
          .toList();

      _cachedProducts = products;
      _error = null;
      _streamController.add(products);
    } catch (e) {
      _cachedProducts = null;
      _error = 'Failed to load products. Please try again.';
      _streamController.addError(_error!);
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return _cachedProducts ?? [];
  }

  @override
  Future<void> addProduct(Product product) async {
    _error = null;
    try {
      final docRef = await _firestore.collection('products').add(product.toFirestore());
      // Create a new product with the generated ID
      final newProduct = product.copyWith(id: docRef.id);
      // Update cache if available
      if (_cachedProducts != null) {
        _cachedProducts = [newProduct, ..._cachedProducts!];
        _streamController.add(_cachedProducts!);
      }
    } catch (e) {
      _error = 'Failed to add product. Please try again.';
      throw Exception(_error);
    }
  }

  @override
  Future<void> updateProduct(Product product) async {
    _error = null;
    try {
      await _firestore.collection('products').doc(product.id).set(product.toFirestore());
      // Update cache if available
      if (_cachedProducts != null) {
        _cachedProducts = _cachedProducts!.map((p) => p.id == product.id ? product : p).toList();
        _streamController.add(_cachedProducts!);
      }
    } catch (e) {
      _error = 'Failed to update product. Please try again.';
      throw Exception(_error);
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    _error = null;
    try {
      await _firestore.collection('products').doc(productId).delete();
      // Update cache if available
      if (_cachedProducts != null) {
        _cachedProducts = _cachedProducts!.where((p) => p.id != productId).toList();
        _streamController.add(_cachedProducts!);
      }
    } catch (e) {
      _error = 'Failed to delete product. Please try again.';
      throw Exception(_error);
    }
  }

  @override
  void dispose() {
    _streamController.close();
    super.dispose();
  }
}