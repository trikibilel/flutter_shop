/// Demo product data for the Computer Shop app.
///
/// Contains 25 realistic computer products with specs and placeholder image URLs.
/// Used by the seed demo products feature (story 5.4).
library;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import '../models/product.dart' show Product, ProductSpecs;

/// List of 25 realistic demo products for seeding.
///
/// Categories: Laptop, Desktop, Monitor, Accessory
/// Brands: Dell, HP, Lenovo, ASUS, Acer, Apple, MSI, Razer, Samsung, LG
const List<Map<String, dynamic>> kDemoProducts = [
  // Laptops
  {
    'name': 'XPS 15',
    'brand': 'Dell',
    'category': 'Laptop',
    'price': 2499.000,
    'stock': 15,
    'specs': {
      'cpu': 'Intel Core i7-13700H',
      'ram': '32 GB DDR5',
      'storage': '1 TB SSD',
      'gpu': 'NVIDIA RTX 4060 8GB',
      'battery': '86 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/dell-xps15/400/300',
  },
  {
    'name': 'MacBook Pro 16',
    'brand': 'Apple',
    'category': 'Laptop',
    'price': 3299.000,
    'stock': 10,
    'specs': {
      'cpu': 'Apple M3 Max',
      'ram': '36 GB',
      'storage': '1 TB SSD',
      'gpu': 'Apple M3 Max 40-core GPU',
      'battery': '100 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/apple-macbook16/400/300',
  },
  {
    'name': 'ThinkPad X1 Carbon Gen 11',
    'brand': 'Lenovo',
    'category': 'Laptop',
    'price': 2199.000,
    'stock': 12,
    'specs': {
      'cpu': 'Intel Core i7-1365U',
      'ram': '32 GB LPDDR5',
      'storage': '1 TB SSD',
      'gpu': 'Intel Iris Xe',
      'battery': '57 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/lenovo-x1carbon/400/300',
  },
  {
    'name': 'ROG Zephyrus G14',
    'brand': 'ASUS',
    'category': 'Laptop',
    'price': 1899.000,
    'stock': 18,
    'specs': {
      'cpu': 'AMD Ryzen 9 7940HS',
      'ram': '32 GB DDR5',
      'storage': '1 TB SSD',
      'gpu': 'NVIDIA RTX 4070 8GB',
      'battery': '76 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/asus-rog-g14/400/300',
  },
  {
    'name': 'Predator Helios 16',
    'brand': 'Acer',
    'category': 'Laptop',
    'price': 2299.000,
    'stock': 8,
    'specs': {
      'cpu': 'Intel Core i9-13900HX',
      'ram': '32 GB DDR5',
      'storage': '2 TB SSD',
      'gpu': 'NVIDIA RTX 4080 12GB',
      'battery': '90 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/acer-predator16/400/300',
  },
  {
    'name': 'Spectre x360 14',
    'brand': 'HP',
    'category': 'Laptop',
    'price': 1599.000,
    'stock': 20,
    'specs': {
      'cpu': 'Intel Core i7-1355U',
      'ram': '16 GB LPDDR5',
      'storage': '512 GB SSD',
      'gpu': 'Intel Iris Xe',
      'battery': '68 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/hp-spectre14/400/300',
  },
  {
    'name': 'Stealth 16 Studio',
    'brand': 'MSI',
    'category': 'Laptop',
    'price': 2799.000,
    'stock': 6,
    'specs': {
      'cpu': 'Intel Core i9-13900H',
      'ram': '64 GB DDR5',
      'storage': '2 TB SSD',
      'gpu': 'NVIDIA RTX 4090 16GB',
      'battery': '99 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/msi-stealth16/400/300',
  },
  {
    'name': 'Blade 16',
    'brand': 'Razer',
    'category': 'Laptop',
    'price': 3499.000,
    'stock': 5,
    'specs': {
      'cpu': 'Intel Core i9-13950HX',
      'ram': '64 GB DDR5',
      'storage': '2 TB SSD',
      'gpu': 'NVIDIA RTX 4090 16GB',
      'battery': '95 Wh',
    },
    'imageUrl': 'https://picsum.photos/seed/razer-blade16/400/300',
  },

  // Desktops
  {
    'name': 'Alienware Aurora R16',
    'brand': 'Dell',
    'category': 'Desktop',
    'price': 2899.000,
    'stock': 8,
    'specs': {
      'cpu': 'Intel Core i9-14900KF',
      'ram': '64 GB DDR5',
      'storage': '2 TB SSD + 2 TB HDD',
      'gpu': 'NVIDIA RTX 4090 24GB',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/alienware-aurora/400/300',
  },
  {
    'name': 'Mac Studio',
    'brand': 'Apple',
    'category': 'Desktop',
    'price': 2999.000,
    'stock': 7,
    'specs': {
      'cpu': 'Apple M2 Ultra',
      'ram': '64 GB',
      'storage': '1 TB SSD',
      'gpu': 'Apple M2 Ultra 76-core GPU',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/apple-macstudio/400/300',
  },
  {
    'name': 'Legion Tower 7i',
    'brand': 'Lenovo',
    'category': 'Desktop',
    'price': 2399.000,
    'stock': 10,
    'specs': {
      'cpu': 'Intel Core i7-14700KF',
      'ram': '32 GB DDR5',
      'storage': '1 TB SSD + 1 TB HDD',
      'gpu': 'NVIDIA RTX 4080 16GB',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/lenovo-legion-tower/400/300',
  },
  {
    'name': 'ROG Strix G35',
    'brand': 'ASUS',
    'category': 'Desktop',
    'price': 3199.000,
    'stock': 5,
    'specs': {
      'cpu': 'AMD Ryzen 9 7950X',
      'ram': '64 GB DDR5',
      'storage': '2 TB SSD',
      'gpu': 'NVIDIA RTX 4090 24GB',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/asus-rog-strix/400/300',
  },
  {
    'name': 'Predator Orion 7000',
    'brand': 'Acer',
    'category': 'Desktop',
    'price': 2699.000,
    'stock': 6,
    'specs': {
      'cpu': 'Intel Core i7-14700K',
      'ram': '32 GB DDR5',
      'storage': '1 TB SSD + 2 TB HDD',
      'gpu': 'NVIDIA RTX 4080 16GB',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/acer-predator-orion/400/300',
  },

  // Monitors
  {
    'name': 'UltraSharp 32 4K',
    'brand': 'Dell',
    'category': 'Monitor',
    'price': 899.000,
    'stock': 25,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/dell-ultrasharp32/400/300',
  },
  {
    'name': 'Odyssey Neo G9',
    'brand': 'Samsung',
    'category': 'Monitor',
    'price': 1899.000,
    'stock': 12,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/samsung-odyssey-g9/400/300',
  },
  {
    'name': 'UltraGear 27GP95R',
    'brand': 'LG',
    'category': 'Monitor',
    'price': 799.000,
    'stock': 30,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/lg-ultragear27/400/300',
  },
  {
    'name': 'ProArt PA32UCG',
    'brand': 'ASUS',
    'category': 'Monitor',
    'price': 2499.000,
    'stock': 8,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/asus-proart32/400/300',
  },

  // Accessories
  {
    'name': 'MX Master 3S',
    'brand': 'Logitech',
    'category': 'Accessory',
    'price': 99.000,
    'stock': 50,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': '70 days',
    },
    'imageUrl': 'https://picsum.photos/seed/logitech-mxmaster3s/400/300',
  },
  {
    'name': 'Huntsman V3 Pro',
    'brand': 'Razer',
    'category': 'Accessory',
    'price': 249.000,
    'stock': 20,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/razer-huntsman-v3/400/300',
  },
  {
    'name': 'Pro X Superlight 2',
    'brand': 'Logitech',
    'category': 'Accessory',
    'price': 159.000,
    'stock': 35,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': '95 hours',
    },
    'imageUrl': 'https://picsum.photos/seed/logitech-prox2/400/300',
  },
  {
    'name': 'Dock Gen 2',
    'brand': 'Lenovo',
    'category': 'Accessory',
    'price': 179.000,
    'stock': 15,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/lenovo-dock-gen2/400/300',
  },
  {
    'name': 'Thunderbolt 4 Dock',
    'brand': 'CalDigit',
    'category': 'Accessory',
    'price': 379.000,
    'stock': 10,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/caldigit-tb4-dock/400/300',
  },
  {
    'name': 'Webcam Brio 500',
    'brand': 'Logitech',
    'category': 'Accessory',
    'price': 129.000,
    'stock': 40,
    'specs': {
      'cpu': 'N/A',
      'ram': 'N/A',
      'storage': 'N/A',
      'gpu': 'N/A',
      'battery': 'N/A',
    },
    'imageUrl': 'https://picsum.photos/seed/logitech-brio500/400/300',
  },
];

/// Creates a list of [Product] objects from the demo data with server timestamps.
List<Product> createDemoProducts() {
  final now = Timestamp.now();
  return kDemoProducts.map((data) {
    return Product(
      id: '', // Firestore will generate the ID
      name: data['name'] as String,
      brand: data['brand'] as String,
      category: data['category'] as String,
      price: data['price'] as num,
      imageUrl: data['imageUrl'] as String?,
      stock: data['stock'] as int,
      specs: ProductSpecs.fromFirestore(data['specs'] as Map<String, dynamic>),
      createdAt: now,
    );
  }).toList();
}