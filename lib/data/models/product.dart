/// Product model for the Computer Shop app.
///
/// Matches the Firestore `products/{productId}` document schema:
/// - name: string
/// - brand: string
/// - category: string
/// - price: number (TND)
/// - imageUrl: string (nullable)
/// - stock: int
/// - specs: { cpu, ram, storage, gpu, battery } (strings, nullable)
/// - createdAt: Timestamp
library;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// Represents a product in the catalog.
class Product {
  /// Creates a [Product].
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.price,
    required this.imageUrl,
    required this.stock,
    required this.specs,
    required this.createdAt,
  });

  /// The product's document ID.
  final String id;

  /// The product's name.
  final String name;

  /// The product's brand.
  final String brand;

  /// The product's category.
  final String category;

  /// The product's price in TND.
  final num price;

  /// The product's image URL (nullable).
  final String? imageUrl;

  /// The product's stock quantity.
  final int stock;

  /// The product's specifications.
  final ProductSpecs specs;

  /// When the product was created.
  final Timestamp createdAt;

  /// Creates a [Product] from a Firestore document snapshot.
  factory Product.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return Product(
      id: id,
      name: data['name'] as String? ?? '',
      brand: data['brand'] as String? ?? '',
      category: data['category'] as String? ?? '',
      price: (data['price'] as num?) ?? 0,
      imageUrl: data['imageUrl'] as String?,
      stock: (data['stock'] as int?) ?? 0,
      specs: ProductSpecs.fromFirestore(data['specs'] as Map<String, dynamic>?),
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
    );
  }

  /// Converts this [Product] to a map for Firestore.
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'brand': brand,
      'category': category,
      'price': price,
      'imageUrl': imageUrl,
      'stock': stock,
      'specs': specs.toFirestore(),
      'createdAt': createdAt,
    };
  }

  /// Creates a copy of this [Product] with the given fields replaced.
  Product copyWith({
    String? id,
    String? name,
    String? brand,
    String? category,
    num? price,
    String? imageUrl,
    int? stock,
    ProductSpecs? specs,
    Timestamp? createdAt,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      stock: stock ?? this.stock,
      specs: specs ?? this.specs,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Whether the product has a valid image URL.
  bool get hasImage => imageUrl != null && imageUrl!.isNotEmpty;

  /// The first letter of the product name for fallback display.
  String get initial => name.isNotEmpty ? name.trim().substring(0, 1).toUpperCase() : '?';

  @override
  String toString() {
    return 'Product(id: $id, name: $name, brand: $brand, price: $price, stock: $stock)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Product &&
        other.id == id &&
        other.name == name &&
        other.brand == brand &&
        other.category == category &&
        other.price == price &&
        other.imageUrl == imageUrl &&
        other.stock == stock &&
        other.specs == specs &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(id, name, brand, category, price, imageUrl, stock, specs, createdAt);
  }
}

/// Product specifications.
class ProductSpecs {
  /// Creates a [ProductSpecs].
  const ProductSpecs({
    this.cpu,
    this.ram,
    this.storage,
    this.gpu,
    this.battery,
  });

  /// CPU specification.
  final String? cpu;

  /// RAM specification.
  final String? ram;

  /// Storage specification.
  final String? storage;

  /// GPU specification.
  final String? gpu;

  /// Battery specification.
  final String? battery;

  /// Creates [ProductSpecs] from Firestore data.
  factory ProductSpecs.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const ProductSpecs();
    return ProductSpecs(
      cpu: data['cpu'] as String?,
      ram: data['ram'] as String?,
      storage: data['storage'] as String?,
      gpu: data['gpu'] as String?,
      battery: data['battery'] as String?,
    );
  }

  /// Converts to Firestore map.
  Map<String, dynamic> toFirestore() {
    return {
      if (cpu != null) 'cpu': cpu,
      if (ram != null) 'ram': ram,
      if (storage != null) 'storage': storage,
      if (gpu != null) 'gpu': gpu,
      if (battery != null) 'battery': battery,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductSpecs &&
        other.cpu == cpu &&
        other.ram == ram &&
        other.storage == storage &&
        other.gpu == gpu &&
        other.battery == battery;
  }

  @override
  int get hashCode {
    return Object.hash(cpu, ram, storage, gpu, battery);
  }
}