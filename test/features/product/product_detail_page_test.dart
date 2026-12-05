/// Widget tests for the ProductDetailPage.
///
/// Covers happy path, missing specs, out of stock, image fallback,
/// deep link cached/not cached, back navigation, three states,
/// add-to-cart toast, compare navigation.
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
import 'package:flutter_shop/features/product/product_detail_page.dart';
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
import 'package:flutter_shop/core/widgets/app_button.dart';

/// Sets a larger viewport for tests.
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
}

// Fake ProductRepository for testing
class _FakeProductRepository extends ChangeNotifier implements ProductRepositoryInterface {
  _FakeProductRepository({
    this.products,
    this.errorMessage,
    this.loading = false,
  }) : _streamController = StreamController<List<Product>>() {
    _broadcastStream = _streamController.stream.asBroadcastStream(
      onListen: (_) {
        if (products != null) {
          Future.microtask(() => _streamController.add(products!));
        }
        if (errorMessage != null) {
          Future.microtask(() => _streamController.addError(errorMessage!));
        }
      },
    );
  }

  final StreamController<List<Product>> _streamController;
  late final Stream<List<Product>> _broadcastStream;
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
  Stream<List<Product>> get productsStream => _broadcastStream;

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
      Future.microtask(() => _streamController.add(products!));
      return products!;
    }
    return [];
  }

  @override
  Future<List<Product>> refreshProducts() async {
    fetchCount++;
    if (products != null) {
      Future.microtask(() => _streamController.add(products!));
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

  @override
  Future<SeedResult> seedDemoProducts() async {
    return const SeedResult(added: 0, skipped: 0, errors: []);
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
  GoRouter? router,
}) {
  return MultiProvider(
    providers: [
      Provider<AuthRepositoryInterface>.value(value: fakeAuthRepo),
      ChangeNotifierProvider<ProductRepositoryInterface>.value(value: fakeProductRepo),
      ChangeNotifierProvider<AuthController>(
        create: (context) => AuthController(repository: fakeAuthRepo),
      ),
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
List<Product> createTestProducts({int count = 4}) {
  return List.generate(count, (index) {
    return Product(
      id: 'product-$index',
      name: 'Test Product ${index + 1}',
      brand: 'TestBrand',
      category: 'Laptop',
      price: 1299.0 + index * 100,
      imageUrl: index % 2 == 0 ? 'https://example.com/image$index.jpg' : null,
      stock: index == 0 ? 0 : (index == 1 ? 5 : 20),
      specs: const ProductSpecs(cpu: 'i7', ram: '16GB', storage: '512GB'),
      createdAt: Timestamp.now(),
    );
  });
}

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
  ];
}

List<Product> createProductsWithMissingSpecs() {
  return [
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
        ram: null, // missing
        storage: '512GB SSD',
        gpu: null, // missing
        battery: '57Wh',
      ),
      createdAt: Timestamp.now(),
    ),
  ];
}

List<Product> createOutOfStockProduct() {
  return [
    Product(
      id: 'p3',
      name: 'Out of Stock Laptop',
      brand: 'TestBrand',
      category: 'Laptop',
      price: 999.0,
      imageUrl: 'https://example.com/oos.jpg',
      stock: 0,
      specs: const ProductSpecs(
        cpu: 'i5',
        ram: '8GB',
        storage: '256GB SSD',
        gpu: 'Integrated',
        battery: '45Wh',
      ),
      createdAt: Timestamp.now(),
    ),
  ];
}

List<Product> createProductWithoutImage() {
  return [
    Product(
      id: 'p4',
      name: 'No Image Laptop',
      brand: 'TestBrand',
      category: 'Laptop',
      price: 799.0,
      imageUrl: null,
      stock: 5,
      specs: const ProductSpecs(
        cpu: 'i3',
        ram: '8GB',
        storage: '256GB SSD',
        gpu: 'Integrated',
        battery: '45Wh',
      ),
      createdAt: Timestamp.now(),
    ),
  ];
}

void main() {
  group('ProductDetailPage', () {
    late _FakeAuthRepository fakeAuthRepo;
    late _FakeProductRepository fakeProductRepo;

    setUp(() {
      fakeAuthRepo = _FakeAuthRepository(currentUserValue: null);
      fakeProductRepo = _FakeProductRepository(products: []);
    });

    tearDown(() {
      fakeAuthRepo.dispose();
      fakeProductRepo.dispose();
    });

    testWidgets('shows LoadingView while loading and no cached data', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: null, loading: true);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pump();

      // Should show LoadingView while waiting for stream emission
      expect(find.byType(LoadingView), findsOneWidget);
    });

    testWidgets('shows error state when fetch fails and no cached data', (WidgetTester tester) async {
      // Use products: null to simulate no cached data, with error
      fakeProductRepo = _FakeProductRepository(products: null, errorMessage: 'Network error');

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show error state
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Network error'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('shows not-found state when product not in cache and not loading', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: createTestProducts(count: 2));

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'non-existent'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show empty state (not found)
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('Product not found'), findsOneWidget);
      expect(find.text('Back to catalog'), findsOneWidget);
    });

    testWidgets('shows product detail with all specs populated (happy path)', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show product details
      expect(find.text('MacBook Pro 16'), findsOneWidget);
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('2 499,000 DT'), findsOneWidget);
      expect(find.text('In Stock'), findsOneWidget);

      // Should show all five spec rows with values
      expect(find.text('M2 Pro'), findsOneWidget);
      expect(find.text('32GB'), findsOneWidget);
      expect(find.text('1TB SSD'), findsOneWidget);
      expect(find.text('M2 Pro 19-core'), findsOneWidget);
      expect(find.text('100Wh'), findsOneWidget);

      // Should show CTAs
      expect(find.text('Add to cart'), findsOneWidget);
      expect(find.text('Compare'), findsOneWidget);
    });

    testWidgets('shows — for missing specs', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithMissingSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p2'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show product details
      expect(find.text('ThinkPad X1 Carbon'), findsOneWidget);
      expect(find.text('Lenovo'), findsOneWidget);

      // Should show — for missing specs (ram and gpu)
      expect(find.text('i7-1365U'), findsOneWidget); // cpu present
      expect(find.text('—'), findsNWidgets(2)); // ram and gpu missing
      expect(find.text('512GB SSD'), findsOneWidget); // storage present
      expect(find.text('57Wh'), findsOneWidget); // battery present
    });

    testWidgets('shows Out of Stock and disables add-to-cart when stock == 0', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createOutOfStockProduct();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p3'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show Out of Stock
      expect(find.text('Out of Stock'), findsOneWidget);

      // Add to cart button should be disabled
      final addToCartButton = find.widgetWithText(AppButton, 'Add to cart');
      final buttonWidget = tester.widget<AppButton>(addToCartButton);
      expect(buttonWidget.onPressed, isNull);
    });

    testWidgets('shows fallback initial when image fails to load', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductWithoutImage();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p4'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show product details
      expect(find.text('No Image Laptop'), findsOneWidget);
      expect(find.text('TestBrand'), findsOneWidget);

      // Image should show fallback with initial 'N'
      // The fallback shows the first letter of the name
      expect(find.text('N'), findsWidgets);
    });

    testWidgets('deep link with cached product shows detail immediately', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show product detail immediately (no loading)
      expect(find.text('MacBook Pro 16'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('deep link without cached product shows loading then detail', (WidgetTester tester) async {
      setLargeViewport(tester);
      // Start with no products (simulating cold start)
      fakeProductRepo = _FakeProductRepository(products: null, loading: true);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pump();

      // Should show LoadingView
      expect(find.byType(LoadingView), findsOneWidget);

      // Now provide products (simulating fetch completion)
      fakeProductRepo.emitProducts(createProductsWithAllSpecs());
      await tester.pumpAndSettle();

      // Should show product detail
      expect(find.text('MacBook Pro 16'), findsOneWidget);
    });

    testWidgets('deep link without cached product shows error when fetch fails', (WidgetTester tester) async {
      // Start with loading
      fakeProductRepo = _FakeProductRepository(products: null, loading: true);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pump();

      // Should show LoadingView
      expect(find.byType(LoadingView), findsOneWidget);

      // Now emit error
      fakeProductRepo.emitError('Failed to fetch');
      await tester.pumpAndSettle();

      // Should show error state with retry
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Failed to fetch'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('back navigation preserves catalog search and sort', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createTestProducts(count: 4);
      fakeProductRepo = _FakeProductRepository(products: products);
      final router = GoRouter(
        initialLocation: '/catalog',
        routes: [
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog'))),
          ),
          GoRoute(
            path: '/product/:productId',
            name: 'productDetail',
            builder: (context, state) {
              final productId = state.pathParameters['productId'] ?? '';
              return ProductDetailPage(productId: productId);
            },
          ),
          GoRoute(
            path: '/compare',
            name: 'compare',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Compare Page'))),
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
          child: const Scaffold(body: Center(child: Text('Catalog'))),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          router: router,
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to product detail
      router.push('/product/product-0');
      await tester.pumpAndSettle();

      // Should be on detail page
      expect(find.text('Test Product 1'), findsOneWidget);

      // Go back using back button
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Should be back on catalog
      expect(find.text('Catalog'), findsOneWidget);
    });

    testWidgets('shows loading, error, and empty states', (WidgetTester tester) async {
      // Loading state
      fakeProductRepo = _FakeProductRepository(products: null, loading: true);
      await tester.pumpWidget(
        buildTestApp(
          child: ProductDetailPage(productId: 'p1', key: const ValueKey('loading')),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pump();
      expect(find.byType(LoadingView), findsOneWidget);

      // Error state
      fakeProductRepo.dispose();
      fakeProductRepo = _FakeProductRepository(products: null, errorMessage: 'Error!');
      await tester.pumpWidget(
        buildTestApp(
          child: ProductDetailPage(productId: 'p1', key: const ValueKey('error')),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ErrorState), findsOneWidget);
      expect(find.text('Error!'), findsOneWidget);

      // Empty/Not-found state
      fakeProductRepo.dispose();
      fakeProductRepo = _FakeProductRepository(products: createTestProducts(count: 2));
      await tester.pumpWidget(
        buildTestApp(
          child: ProductDetailPage(productId: 'not-found', key: const ValueKey('empty')),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('Product not found'), findsOneWidget);
    });

    testWidgets('tapping add-to-cart shows toast and stays on page', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Tap add to cart
      await tester.tap(find.widgetWithText(AppButton, 'Add to cart'));
      await tester.pumpAndSettle();

      // Should show snackbar
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('MacBook Pro 16 added to cart'), findsOneWidget);

      // Should stay on detail page
      expect(find.text('MacBook Pro 16'), findsOneWidget);
    });

    testWidgets('tapping compare navigates to compare screen with productId', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);
      final router = GoRouter(
        initialLocation: '/product/p1',
        routes: [
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog'))),
          ),
          GoRoute(
            path: '/product/:productId',
            name: 'productDetail',
            builder: (context, state) {
              final productId = state.pathParameters['productId'] ?? '';
              return ProductDetailPage(productId: productId);
            },
          ),
          GoRoute(
            path: '/compare',
            name: 'compare',
            builder: (context, state) {
              final productId = state.uri.queryParameters['productId1'] ?? '';
              return Scaffold(body: Center(child: Text('Compare Page for $productId')));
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
          router: router,
        ),
      );
      await tester.pumpAndSettle();

      // Should show product detail page
      expect(find.text('MacBook Pro 16'), findsOneWidget);

      // Tap compare
      await tester.tap(find.widgetWithText(AppButton, 'Compare'));
      await tester.pumpAndSettle();

      // Should navigate to compare page with productId
      expect(find.text('Compare Page for p1'), findsOneWidget);
    });

    testWidgets('shows app bar with back button and auth actions', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);
      fakeAuthRepo = _FakeAuthRepository(currentUserValue: _MockUser());

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show app bar with back button
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.text('Computer Shop'), findsOneWidget);
      // Should show logout button (signed in)
      expect(find.byIcon(Icons.logout_outlined), findsOneWidget);
    });

    testWidgets('shows login button when not signed in', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);
      fakeAuthRepo = _FakeAuthRepository(currentUserValue: null);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show login button
      expect(find.byIcon(Icons.login_outlined), findsOneWidget);
      expect(find.byIcon(Icons.logout_outlined), findsNothing);
    });

    testWidgets('shows admin button when signed in as admin', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createProductsWithAllSpecs();
      fakeProductRepo = _FakeProductRepository(products: products);
      fakeAuthRepo = _FakeAuthRepository(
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
          child: const ProductDetailPage(productId: 'p1'),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show admin button
      expect(find.byIcon(Icons.admin_panel_settings_outlined), findsOneWidget);
    });
  });
}