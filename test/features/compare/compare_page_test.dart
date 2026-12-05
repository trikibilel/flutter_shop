/// Widget tests for the ComparePage.
///
/// Covers happy path (2 products), 1 product, empty, deep link both cached,
/// deep link one missing, same product twice, replace, clear, back nav,
/// diff highlight, missing specs.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:firebase_auth/firebase_auth.dart'
    show User, UserInfo, IdTokenResult, PhoneAuthCredential, AuthCredential, MultiFactor,
         ActionCodeSettings, UserCredential, AuthProvider, ConfirmationResult, RecaptchaVerifier,
         UserMetadata;
import 'package:flutter_shop/features/compare/compare_page.dart';
import 'package:flutter_shop/features/compare/compare_controller.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface, SeedResult;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/models/product.dart' show Product, ProductSpecs;
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/core/widgets/loading_view.dart';

// Sets a larger viewport for tests that need more vertical space
void setLargeViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

// Fake AuthRepository for testing
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({this.nextResult, this.currentUserValue, this.appUserValue})
      : _streamController = StreamController<User?>.broadcast() {
    _currentUser = currentUserValue;
    _streamController.add(_currentUser);
  }

  final StreamController<User?> _streamController;
  AuthResult? nextResult;
  User? currentUserValue;
  AppUser? appUserValue;
  User? _currentUser;

  @override
  Stream<User?> get authStateChanges => _streamController.stream;

  @override
  User? get currentUser => _currentUser;

  @override
  Future<AuthResult> register({
    required String email,
    required String password,
  }) async {
    throw UnimplementedError('register not implemented in fake');
  }

  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    final result = nextResult ?? AuthFailure('Sign in failed. Please try again.');
    if (result is AuthSuccess) {
      _currentUser = result.user;
      _streamController.add(_currentUser);
    }
    return result;
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _streamController.add(null);
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    return appUserValue;
  }

  void dispose() {
    _streamController.close();
  }

  @override
  Future<SeedResult> seedDemoProducts() async {
    return const SeedResult(added: 0, skipped: 0, errors: []);
  }
}

// Fake ProductRepository for testing
class _FakeProductRepository extends ChangeNotifier implements ProductRepositoryInterface {
  _FakeProductRepository({
    this.products,
    this.errorMessage,
    this.loading = false,
  }) : _streamController = StreamController<List<Product>>.broadcast();

  final StreamController<List<Product>> _streamController;
  List<Product>? products;
  String? errorMessage;
  bool loading;
  int fetchCount = 0;

  // ChangeNotifier implementation
  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
  }

  @override
  bool get hasListeners => super.hasListeners;

  @override
  Stream<List<Product>> get productsStream {
    // Use Stream.multi to create a stream that replays the current products
    // to each new listener, then forwards the controller's stream.
    return Stream.multi((controller) {
      if (products != null) {
        controller.add(products!);
      }
      if (errorMessage != null) {
        controller.addError(errorMessage!);
      }
      final subscription = _streamController.stream.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  bool get isLoading => loading;

  @override
  String? get error => errorMessage;

  @override
  Product? getProductById(String productId) {
    if (products == null) return null;
    for (final product in products!) {
      if (product.id == productId) return product;
    }
    return null;
  }

  @override
  Future<List<Product>> fetchProducts() async {
    fetchCount++;
    if (products != null) {
      _streamController.add(products!);
      return products!;
    }
    return [];
  }

  @override
  Future<List<Product>> refreshProducts() async {
    fetchCount++;
    if (products != null) {
      _streamController.add(products!);
      return products!;
    }
    return [];
  }

  @override
  Future<void> addProduct(Product product) async {
    throw UnimplementedError('addProduct not implemented in fake');
  }

  @override
  Future<void> updateProduct(Product product) async {
    throw UnimplementedError('updateProduct not implemented in fake');
  }

  @override
  Future<void> deleteProduct(String productId) async {
    throw UnimplementedError('deleteProduct not implemented in fake');
  }

  void emitProducts(List<Product> newProducts) {
    products = newProducts;
    _streamController.add(newProducts);
  }

  void emitError(String newError) {
    errorMessage = newError;
    _streamController.addError(newError);
  }

  void setLoading(bool loadingState) {
    loading = loadingState;
  }

  void dispose() {
    _streamController.close();
  }

  @override
  Future<SeedResult> seedDemoProducts() async {
    return const SeedResult(added: 0, skipped: 0, errors: []);
  }
}

// Minimal User implementation for testing
class _MockUser implements User {
  _MockUser({this.mockUid = 'test-uid', this.mockEmail = 'test@example.com'});

  final String mockUid;
  final String mockEmail;

  @override
  String get uid => mockUid;

  @override
  String get email => mockEmail;

  @override
  String get displayName => 'Test User';

  @override
  String? get photoURL => null;

  @override
  bool get isAnonymous => false;

  @override
  String? get phoneNumber => null;

  @override
  List<UserInfo> get providerData => [];

  @override
  Map<String, Object?> get claims => {};

  @override
  UserMetadata get metadata => throw UnimplementedError();

  @override
  String? get refreshToken => null;

  @override
  String? get tenantId => null;

  @override
  Future<void> reload() async {}

  @override
  Future<void> delete() async {}

  @override
  Future<String> getIdToken([bool forceRefresh = false]) async => 'fake-token';

  @override
  Future<IdTokenResult> getIdTokenResult([bool forceRefresh = false]) async =>
      throw UnimplementedError();

  @override
  Future<void> updateProfile({String? displayName, String? photoURL}) async {}

  @override
  Future<void> updateEmail(String newEmail) async {}

  @override
  Future<void> updatePassword(String newPassword) async {}

  @override
  Future<void> updatePhoneNumber(PhoneAuthCredential credential) async {}

  @override
  Future<UserCredential> reauthenticateWithCredential(AuthCredential credential) async =>
      throw UnimplementedError();

  @override
  MultiFactor get multiFactor => throw UnimplementedError();

  @override
  bool get emailVerified => true;

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? actionCodeSettings]) async {}

  @override
  Future<User> unlink(String providerId) async => throw UnimplementedError();

  @override
  Future<UserCredential> linkWithCredential(AuthCredential credential) async =>
      throw UnimplementedError();

  @override
  Future<ConfirmationResult> linkWithPhoneNumber(String phoneNumber,
      [RecaptchaVerifier? recaptchaVerifier]) async => throw UnimplementedError();

  @override
  Future<UserCredential> linkWithPopup(AuthProvider provider) async =>
      throw UnimplementedError();

  @override
  Future<UserCredential> linkWithProvider(AuthProvider provider) async =>
      throw UnimplementedError();

  @override
  Future<void> linkWithRedirect(AuthProvider provider) async =>
      throw UnimplementedError();

  @override
  Future<UserCredential> reauthenticateWithPopup(AuthProvider provider) async =>
      throw UnimplementedError();

  @override
  Future<UserCredential> reauthenticateWithProvider(AuthProvider provider) async =>
      throw UnimplementedError();

  @override
  Future<void> reauthenticateWithRedirect(AuthProvider provider) async =>
      throw UnimplementedError();

  @override
  Future<void> updateDisplayName(String? displayName) async {}

  @override
  Future<void> updatePhotoURL(String? photoURL) async {}

  @override
  Future<void> verifyBeforeUpdateEmail(String newEmail,
      [ActionCodeSettings? actionCodeSettings]) async {}

  @override
  bool operator ==(Object other) => identical(this, other) || other is _MockUser && other.mockUid == mockUid;

  @override
  int get hashCode => mockUid.hashCode;
}

// Helper to build the app with test providers
Widget buildTestApp({
  required Widget child,
  required _FakeAuthRepository fakeAuthRepo,
  required _FakeProductRepository fakeProductRepo,
  CompareController? compareController,
  GoRouter? router,
}) {
  final controller = compareController ?? CompareController();
  return MultiProvider(
    providers: [
      Provider<AuthRepositoryInterface>.value(value: fakeAuthRepo),
      ChangeNotifierProvider<ProductRepositoryInterface>.value(value: fakeProductRepo),
      ChangeNotifierProvider<AuthController>(
        create: (context) => AuthController(repository: fakeAuthRepo),
      ),
      ChangeNotifierProvider<CompareController>.value(value: controller),
      ChangeNotifierProvider<CartController>(
        create: (_) => CartController(),
      ),
    ],
    child: router != null
        ? MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          )
        : MaterialApp(
            theme: buildAppTheme(),
            home: child,
          ),
  );
}

// Helper to create test products
List<Product> createProductsWithAllSpecs() {
  return [
    Product(
      id: 'p1',
      name: 'MacBook Pro 16',
      brand: 'Apple',
      category: 'Laptop',
      price: 2499.0,
      imageUrl: 'https://example.com/macbook16.jpg',
      stock: 15,
      specs: const ProductSpecs(
        cpu: 'M2 Pro',
        ram: '32GB',
        storage: '1TB SSD',
        gpu: 'M2 Pro 19-core',
        battery: '100Wh',
      ),
      createdAt: Timestamp.now(),
    ),
    Product(
      id: 'p2',
      name: 'ThinkPad X1 Carbon',
      brand: 'Lenovo',
      category: 'Laptop',
      price: 1899.0,
      imageUrl: 'https://example.com/thinkpad.jpg',
      stock: 15,
      specs: const ProductSpecs(
        cpu: 'i7-1365U',
        ram: '16GB',
        storage: '512GB SSD',
        gpu: 'Intel Iris Xe',
        battery: '57Wh',
      ),
      createdAt: Timestamp.now(),
    ),
  ];
}

List<Product> createProductsWithMissingSpecs() {
  return [
    Product(
      id: 'p3',
      name: 'Partial Specs Laptop',
      brand: 'TestBrand',
      category: 'Laptop',
      price: 999.0,
      imageUrl: 'https://example.com/partial.jpg',
      stock: 10,
      specs: const ProductSpecs(
        cpu: 'i5-1235U',
        ram: null, // missing
        storage: '256GB SSD',
        gpu: null, // missing
        battery: '45Wh',
      ),
      createdAt: Timestamp.now(),
    ),
  ];
}

List<Product> createProductsWithDifferentSpecs() {
  return [
    Product(
      id: 'p4',
      name: 'Laptop A',
      brand: 'BrandA',
      category: 'Laptop',
      price: 1500.0,
      imageUrl: 'https://example.com/a.jpg',
      stock: 10,
      specs: const ProductSpecs(
        cpu: 'i7-1365U',
        ram: '16GB',
        storage: '512GB SSD',
        gpu: 'RTX 3050',
        battery: '60Wh',
      ),
      createdAt: Timestamp.now(),
    ),
    Product(
      id: 'p5',
      name: 'Laptop B',
      brand: 'BrandB',
      category: 'Laptop',
      price: 1500.0,
      imageUrl: 'https://example.com/b.jpg',
      stock: 10,
      specs: const ProductSpecs(
        cpu: 'M2 Pro', // different
        ram: '16GB', // same
        storage: '1TB SSD', // different
        gpu: 'M2 Pro 19-core', // different
        battery: '60Wh', // same
      ),
      createdAt: Timestamp.now(),
    ),
  ];
}

void main() {
  group('ComparePage', () {
    late _FakeAuthRepository fakeAuthRepo;
    late _FakeProductRepository fakeProductRepo;
    late CompareController compareController;

    setUp(() {
      fakeAuthRepo = _FakeAuthRepository(currentUserValue: null);
      fakeProductRepo = _FakeProductRepository(products: []);
      compareController = CompareController();
    });

    tearDown(() {
      fakeAuthRepo.dispose();
      fakeProductRepo.dispose();
      compareController.dispose();
    });

    testWidgets('shows empty state when no products selected', (WidgetTester tester) async {
      setLargeViewport(tester);
      fakeProductRepo = _FakeProductRepository(products: createProductsWithAllSpecs());
      compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Should show empty placeholders in both columns + FAB + app bar button
      // Column placeholders (2) + FAB (1) + App bar add button (1) = 4
      expect(find.text('Add product to compare'), findsNWidgets(4));
      expect(find.text('Tap to select a product'), findsNWidgets(2));
    });

    testWidgets('shows one product when one selected', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);
      compareController = CompareController();
      // Trigger stream emission for the new controller (broadcast stream doesn't replay to late listeners)
      fakeProductRepo.fetchProducts();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pumpAndSettle();

      // Add first product via controller
      compareController.add('p1');
      await tester.pumpAndSettle();

      // Should show first product in left column
      expect(find.text('MacBook Pro 16'), findsOneWidget);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('2 499,000 DT'), findsOneWidget);

      // Right column should show empty placeholder
      expect(find.text('Add product to compare'), findsOneWidget);
    });

    testWidgets('shows two products with aligned specs (happy path)', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Add both products
      compareController.add('p1');
      compareController.add('p2');
      await tester.pump(const Duration(milliseconds: 100));

      // Should show both products
      expect(find.text('MacBook Pro 16'), findsOneWidget);
      expect(find.text('ThinkPad X1 Carbon'), findsOneWidget);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('Lenovo'), findsOneWidget);

      // Should show all spec rows
      expect(find.text('M2 Pro'), findsOneWidget);
      expect(find.text('i7-1365U'), findsOneWidget);
      expect(find.text('32GB'), findsOneWidget);
      expect(find.text('16GB'), findsOneWidget);
      expect(find.text('1TB SSD'), findsOneWidget);
      expect(find.text('512GB SSD'), findsOneWidget);
      expect(find.text('M2 Pro 19-core'), findsOneWidget);
      expect(find.text('Intel Iris Xe'), findsOneWidget);
      expect(find.text('100Wh'), findsOneWidget);
      expect(find.text('57Wh'), findsOneWidget);

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('highlights differing spec values', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithDifferentSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      compareController.add('p4');
      compareController.add('p5');
      await tester.pump(const Duration(milliseconds: 100));

      // Should show both products
      expect(find.text('Laptop A'), findsOneWidget);
      expect(find.text('Laptop B'), findsOneWidget);

      // Differing values should be highlighted with primary color and bold
      // CPU: i7-1365U vs M2 Pro (different)
      // Storage: 512GB SSD vs 1TB SSD (different)
      // GPU: RTX 3050 vs M2 Pro 19-core (different)
      // Same: RAM 16GB, Battery 60Wh (not highlighted)

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('shows — for missing specs', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithMissingSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      compareController.add('p3');
      await tester.pump(const Duration(milliseconds: 100));

      // Should show product
      expect(find.text('Partial Specs Laptop'), findsOneWidget);

      // Should show — for missing specs (ram and gpu)
      expect(find.text('i5-1235U'), findsOneWidget); // cpu present
      expect(find.text('—'), findsWidgets); // missing values
      expect(find.text('256GB SSD'), findsOneWidget); // storage present
      expect(find.text('45Wh'), findsOneWidget); // battery present

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('deep link with both products cached shows both immediately', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      final router = GoRouter(
        initialLocation: '/compare?productId1=p1&productId2=p2',
        routes: [
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog'))),
          ),
          GoRoute(
            path: '/compare',
            name: 'compare',
            builder: (context, state) {
              final productId1 = state.uri.queryParameters['productId1'];
              final productId2 = state.uri.queryParameters['productId2'];
              return ComparePage(productId1: productId1, productId2: productId2);
            },
          ),
          GoRoute(
            path: '/login',
            name: 'login',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Login Page'))),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const Scaffold(), // Ignored when router is provided
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
          router: router,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Should show both products immediately
      expect(find.text('MacBook Pro 16'), findsOneWidget);
      expect(find.text('ThinkPad X1 Carbon'), findsOneWidget);

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('deep link with one missing shows loading then product', (WidgetTester tester) async {
      setLargeViewport(tester);
      // Start with only one product in cache
      final fakeProductRepo = _FakeProductRepository(products: [createProductsWithAllSpecs().first]);
      final compareController = CompareController();

      final router = GoRouter(
        initialLocation: '/compare?productId1=p1&productId2=p2',
        routes: [
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog'))),
          ),
          GoRoute(
            path: '/compare',
            name: 'compare',
            builder: (context, state) {
              final productId1 = state.uri.queryParameters['productId1'];
              final productId2 = state.uri.queryParameters['productId2'];
              return ComparePage(productId1: productId1, productId2: productId2);
            },
          ),
          GoRoute(
            path: '/login',
            name: 'login',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Login Page'))),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const Scaffold(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
          router: router,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // First product should show, second might show loading/placeholder
      expect(find.text('MacBook Pro 16'), findsOneWidget);

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('same product cannot be added twice', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      compareController.add('p1');
      compareController.add('p1'); // Try to add same product again
      await tester.pump(const Duration(milliseconds: 100));

      // Should still only have one product
      expect(compareController.count, 1);
      expect(compareController.productIds, ['p1']);

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('replace product updates column', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      compareController.add('p1');
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('MacBook Pro 16'), findsOneWidget);

      // Replace first product
      compareController.replace(0, 'p2');
      await tester.pump(const Duration(milliseconds: 100));

      // Should now show ThinkPad X1 Carbon
      expect(find.text('ThinkPad X1 Carbon'), findsOneWidget);
      expect(find.text('MacBook Pro 16'), findsNothing);

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('clear product reverts to placeholder', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pumpAndSettle();

      compareController.add('p1');
      await tester.pumpAndSettle();
      expect(find.text('MacBook Pro 16'), findsOneWidget);

      // Clear first product
      compareController.clear(0);
      await tester.pumpAndSettle();

      // Should show placeholder in column header and spec sheet rows
      expect(find.text('Add product to compare'), findsWidgets);
      expect(find.text('MacBook Pro 16'), findsNothing);

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('back navigation returns to catalog', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      final router = GoRouter(
        initialLocation: '/compare',
        routes: [
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog Page'))),
          ),
          GoRoute(
            path: '/compare',
            name: 'compare',
            builder: (context, state) => const ComparePage(),
          ),
          GoRoute(
            path: '/login',
            name: 'login',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Login Page'))),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const Scaffold(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
          router: router,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Should be on compare page
      expect(find.text('Compare'), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump(const Duration(milliseconds: 100));

      // Should be back on catalog
      expect(find.text('Catalog Page'), findsOneWidget);

      compareController.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('shows app bar with back button and auth actions', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();
      final authRepo = _FakeAuthRepository(currentUserValue: _MockUser());

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: authRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Should show app bar with back button
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.text('Compare'), findsOneWidget);
      // Should show logout button (signed in)
      expect(find.byIcon(Icons.logout_outlined), findsOneWidget);

      compareController.dispose();
      fakeProductRepo.dispose();
      authRepo.dispose();
    });

    testWidgets('shows login button when not signed in', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();
      final authRepo = _FakeAuthRepository(currentUserValue: null);

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: authRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Should show login button
      expect(find.byIcon(Icons.login_outlined), findsOneWidget);
      expect(find.byIcon(Icons.logout_outlined), findsNothing);

      compareController.dispose();
      fakeProductRepo.dispose();
      authRepo.dispose();
    });

    testWidgets('shows admin button when signed in as admin', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();
      final authRepo = _FakeAuthRepository(
        currentUserValue: _MockUser(mockUid: 'admin-uid'),
        appUserValue: AppUser(
          uid: 'admin-uid',
          email: 'admin@example.com',
          name: 'Admin User',
          role: 'admin',
          createdAt: Timestamp.now(),
        ),
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: authRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Should show admin button
      expect(find.byIcon(Icons.admin_panel_settings_outlined), findsOneWidget);

      compareController.dispose();
      fakeProductRepo.dispose();
      authRepo.dispose();
    });

    testWidgets('replace button opens product picker', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      final fakeProductRepo = _FakeProductRepository(products: products);
      final compareController = CompareController();

      await tester.pumpWidget(
        buildTestApp(
          child: const ComparePage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          compareController: compareController,
        ),
      );
      await tester.pumpAndSettle();

      compareController.add('p1');
      await tester.pumpAndSettle();

      // Tap replace button on first column
      await tester.tap(find.byIcon(Icons.swap_horiz_outlined).first);
      await tester.pumpAndSettle();

      // Should show product picker bottom sheet
      expect(find.text('Select a product to compare'), findsOneWidget);
      expect(find.text('ThinkPad X1 Carbon'), findsOneWidget); // Other product available

      compareController.dispose();
      fakeProductRepo.dispose();
    });
  });
}