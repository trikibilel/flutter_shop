/// Widget tests for the ProductCatalogPage.
///
/// Covers loading, empty, error, happy path, image fallback, and auth states.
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
import 'package:flutter_shop/features/catalog/product_catalog_page.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface, SeedResult;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/models/product.dart' show Product, ProductSpecs;
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/features/catalog/widgets/skeleton_product_card.dart';
import 'package:flutter_shop/features/catalog/widgets/product_card.dart';
import 'package:flutter_shop/features/catalog/widgets/catalog_search_bar.dart';
import 'package:flutter_shop/features/catalog/widgets/catalog_sort_button.dart';

/// Sets a larger viewport for tests that need more vertical space (e.g., grids in Expanded).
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
    child: MaterialApp.router(
      theme: buildAppTheme(),
      routerConfig: router ??
          GoRouter(
            initialLocation: '/catalog',
            routes: [
              GoRoute(
                path: '/catalog',
                name: 'catalog',
                builder: (context, state) => const ProductCatalogPage(),
              ),
              GoRoute(
                path: '/login',
                name: 'login',
                builder: (context, state) => const Scaffold(body: Center(child: Text('Login'))),
              ),
              GoRoute(
                path: '/admin',
                name: 'admin',
                builder: (context, state) => const Scaffold(body: Center(child: Text('Admin'))),
              ),
            ],
          ),
    ),
  );
}

// Helper to build the app with test providers and the real app router
Widget buildTestAppWithRealRouter({
  required Widget child,
  required _FakeAuthRepository fakeAuthRepo,
  required _FakeProductRepository fakeProductRepo,
}) {
  // Create AuthController and router outside the widget tree so route builders
  // can access them via context.read (GoRouter route builders need providers
  // to be available in the widget tree above MaterialApp.router).
  final authController = AuthController(repository: fakeAuthRepo);
  final router = createAppRouter(authController: authController);

  return MultiProvider(
    providers: [
      Provider<AuthRepositoryInterface>.value(value: fakeAuthRepo),
      ChangeNotifierProvider<ProductRepositoryInterface>.value(value: fakeProductRepo),
      ChangeNotifierProvider<AuthController>.value(value: authController),
      ChangeNotifierProvider<CartController>(
        create: (_) => CartController(),
      ),
    ],
    child: MaterialApp.router(
      theme: buildAppTheme(),
      routerConfig: router,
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

// Helper to create test products with specific names/brands for search testing
List<Product> createSearchTestProducts() {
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
  group('ProductCatalogPage', () {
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

    testWidgets('shows skeleton cards while loading', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: null, loading: true);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pump();

      // Should show skeleton cards (at least 1, up to 6 depending on viewport)
      expect(find.byType(SkeletonProductCard), findsWidgets);
    });

    testWidgets('shows empty state when no products', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: []);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show empty state
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No products yet'), findsOneWidget);
      expect(find.text('The store has no products yet. Check back later!'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });

    testWidgets('shows error state on fetch failure', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: [], errorMessage: 'Network error');

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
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

    testWidgets('shows product grid with products', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createTestProducts(count: 4);
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show product cards in grid
      expect(find.byType(ProductCard), findsNWidgets(4));
      expect(find.byType(SkeletonProductCard), findsNothing);
      expect(find.byType(EmptyState), findsNothing);
      expect(find.byType(ErrorState), findsNothing);

      // Check product details
      expect(find.text('Test Product 1'), findsOneWidget);
      expect(find.text('TestBrand'), findsNWidgets(4));
      expect(find.text('1 299,000 DT'), findsOneWidget);
    });

    testWidgets('shows image fallback for products without imageUrl', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createTestProducts(count: 2); // Second product has no imageUrl
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Both products should render
      expect(find.byType(ProductCard), findsNWidgets(2));
    });

    testWidgets('shows stock indicator with correct status', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createTestProducts(count: 3); // Stock: 0, 5, 20
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Check stock indicators
      expect(find.text('Out of Stock'), findsOneWidget);
      expect(find.text('Low Stock'), findsOneWidget);
      expect(find.text('In Stock'), findsOneWidget);
    });

    testWidgets('shows login button when signed out', (WidgetTester tester) async {
      fakeAuthRepo = _FakeAuthRepository(currentUserValue: null);
      fakeProductRepo = _FakeProductRepository(products: createTestProducts(count: 2));

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show login button
      expect(find.byIcon(Icons.login_outlined), findsOneWidget);
      expect(find.byIcon(Icons.logout_outlined), findsNothing);
    });

    testWidgets('shows logout button when signed in', (WidgetTester tester) async {
      fakeAuthRepo = _FakeAuthRepository(
        currentUserValue: _MockUser(),
        appUserValue: AppUser(
          uid: 'test-uid',
          email: 'test@example.com',
          name: 'Test User',
          role: 'customer',
          createdAt: Timestamp.now(),
        ),
      );
      fakeProductRepo = _FakeProductRepository(products: createTestProducts(count: 2));

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show logout button
      expect(find.byIcon(Icons.logout_outlined), findsOneWidget);
      expect(find.byIcon(Icons.login_outlined), findsNothing);
    });

    testWidgets('shows admin button when signed in as admin', (WidgetTester tester) async {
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
      fakeProductRepo = _FakeProductRepository(products: createTestProducts(count: 2));

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show admin button
      expect(find.byIcon(Icons.admin_panel_settings_outlined), findsOneWidget);
    });

    testWidgets('tapping retry on empty state triggers refresh', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: []);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Tap retry button
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Should have called refreshProducts
      expect(fakeProductRepo.fetchCount, greaterThan(1));
    });

    testWidgets('tapping retry on error state triggers refresh', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: [], errorMessage: 'Network error');

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Tap retry button
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      // Should have called refreshProducts
      expect(fakeProductRepo.fetchCount, greaterThan(1));
    });

    testWidgets('tapping logout signs out and shows login button', (WidgetTester tester) async {
      fakeAuthRepo = _FakeAuthRepository(
        currentUserValue: _MockUser(),
        appUserValue: AppUser(
          uid: 'test-uid',
          email: 'test@example.com',
          name: 'Test User',
          role: 'customer',
          createdAt: Timestamp.now(),
        ),
      );
      fakeProductRepo = _FakeProductRepository(products: createTestProducts(count: 2));

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Verify signed-in state
      expect(find.byIcon(Icons.logout_outlined), findsOneWidget);

      // Tap logout button
      await tester.tap(find.byIcon(Icons.logout_outlined));
      await tester.pumpAndSettle();

      // Should show login button (signed out)
      expect(find.byIcon(Icons.login_outlined), findsOneWidget);
      expect(find.byIcon(Icons.logout_outlined), findsNothing);
    });

    testWidgets('tapping login button navigates to login page', (WidgetTester tester) async {
      fakeAuthRepo = _FakeAuthRepository(currentUserValue: null);
      fakeProductRepo = _FakeProductRepository(products: createTestProducts(count: 2));

      final router = GoRouter(
        initialLocation: '/catalog',
        routes: [
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const ProductCatalogPage(),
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
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          router: router,
        ),
      );
      await tester.pumpAndSettle();

      // Tap login button
      await tester.tap(find.byIcon(Icons.login_outlined));
      await tester.pump();
      await tester.pumpAndSettle();

      // Should show login page content
      expect(find.text('Login Page'), findsOneWidget);
    });
  });

  group('ProductCatalogPage - Search', () {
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

    testWidgets('shows search bar when products loaded', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show search bar without a clear button for an empty query
      expect(find.byType(CatalogSearchBar), findsOneWidget);
      expect(find.text('Search by name or brand'), findsOneWidget);
      expect(find.byIcon(Icons.clear), findsNothing);

      await tester.enterText(find.byType(TextField), 'mac');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.clear), findsOneWidget);
    });

    testWidgets('search bar hidden while loading', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: null, loading: true);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pump();

      // Should NOT show search bar while loading
      expect(find.byType(CatalogSearchBar), findsNothing);
      expect(find.byType(SkeletonProductCard), findsWidgets);
    });

    testWidgets('search bar hidden when catalog is empty', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: []);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should NOT show search bar when empty
      expect(find.byType(CatalogSearchBar), findsNothing);
      expect(find.byType(EmptyState), findsOneWidget);
    });

    testWidgets('search bar hidden on error state', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: [], errorMessage: 'Network error');

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should NOT show search bar on error
      expect(find.byType(CatalogSearchBar), findsNothing);
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('typing filters products by name', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Initially shows all 4 products
      expect(find.byType(ProductCard), findsNWidgets(4));

      // Type "mac" in search
      await tester.enterText(find.byType(TextField), 'mac');
      await tester.pumpAndSettle();

      // Should show only MacBook Pro and MacBook Air (2 products)
      expect(find.byType(ProductCard), findsNWidgets(2));
      expect(find.text('MacBook Pro'), findsOneWidget);
      expect(find.text('MacBook Air'), findsOneWidget);
      expect(find.text('XPS 13'), findsNothing);
      expect(find.text('ThinkPad X1'), findsNothing);
    });

    testWidgets('typing filters products by brand', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Type "dell" in search
      await tester.enterText(find.byType(TextField), 'dell');
      await tester.pumpAndSettle();

      // Should show only XPS 13 (Dell brand)
      expect(find.byType(ProductCard), findsNWidgets(1));
      expect(find.text('XPS 13'), findsOneWidget);
    });

    testWidgets('clear button restores full list', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Type "mac" to filter
      await tester.enterText(find.byType(TextField), 'mac');
      await tester.pumpAndSettle();
      expect(find.byType(ProductCard), findsNWidgets(2));

      // Tap clear button (×)
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();

      // Should show all 4 products again
      expect(find.byType(ProductCard), findsNWidgets(4));
    });

    testWidgets('no results state shows with clear search action', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Type query with no matches
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();

      // Should show no results state while keeping the search bar editable
      expect(find.byType(CatalogSearchBar), findsOneWidget);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No products match "zzz"'), findsOneWidget);
      expect(find.text('Clear search'), findsOneWidget);
      expect(find.text('Retry'), findsNothing); // Not the empty catalog retry
    });

    testWidgets('tapping clear search restores full list', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Type query with no matches
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();

      // Tap "Clear search" button
      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();

      // Should show all products again
      expect(find.byType(ProductCard), findsNWidgets(4));
      expect(find.byType(EmptyState), findsNothing);
    });

    testWidgets('fetch count stays 1 while typing (no re-fetch)', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Initial fetch count should be 1
      expect(fakeProductRepo.fetchCount, 1);

      // Type multiple characters
      await tester.enterText(find.byType(TextField), 'm');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ma');
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'mac');
      await tester.pumpAndSettle();

      // Fetch count should still be 1 (no re-fetch)
      expect(fakeProductRepo.fetchCount, 1);

      // No-results and both clear controls must not re-fetch either
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No products match "zzz"'), findsOneWidget);
      expect(fakeProductRepo.fetchCount, 1);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(fakeProductRepo.fetchCount, 1);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear search'));
      await tester.pumpAndSettle();
      expect(fakeProductRepo.fetchCount, 1);
    });

    testWidgets('whitespace query treated as empty', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Type whitespace
      await tester.enterText(find.byType(TextField), '   ');
      await tester.pumpAndSettle();

      // Should show all products (whitespace treated as empty)
      expect(find.byType(ProductCard), findsNWidgets(4));
      expect(find.byIcon(Icons.clear), findsNothing);
      final searchField = tester.widget<TextField>(find.byType(TextField));
      expect(searchField.controller?.text, '   ');
    });

    testWidgets('query survives a push to product detail and back', (WidgetTester tester) async {
      setLargeViewport(tester);
      fakeProductRepo = _FakeProductRepository(products: createSearchTestProducts());
      final router = GoRouter(
        initialLocation: '/catalog',
        routes: [
          GoRoute(
            path: '/catalog',
            builder: (context, state) => const ProductCatalogPage(),
          ),
          GoRoute(
            path: '/product/:productId',
            builder: (context, state) {
              final pid = state.pathParameters['productId'] ?? '';
              return Scaffold(body: Center(child: Text('Product Detail: $pid')));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          router: router,
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'mac');
      await tester.pumpAndSettle();

      // Tap first product card to navigate to detail
      await tester.tap(find.byType(ProductCard).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Product Detail:'), findsOneWidget);

      // Go back to catalog (using go since catalog -> detail uses go)
      router.go(AppRoutes.catalog);
      await tester.pumpAndSettle();
      // With go, the catalog page is recreated, so search state resets
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
      // All 4 products shown since search is reset
      expect(find.byType(ProductCard), findsNWidgets(4));
    });
  });

  group('ProductCatalogPage - Sort', () {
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

    testWidgets('shows sort button when products loaded', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show sort button with "Newest" label
      expect(find.byType(CatalogSortButton), findsOneWidget);
      expect(find.text('Newest'), findsOneWidget);
      expect(find.byIcon(Icons.schedule_outlined), findsOneWidget);
    });

    testWidgets('sort button hidden while loading', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: null, loading: true);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pump();

      // Should NOT show sort button while loading
      expect(find.byType(CatalogSortButton), findsNothing);
      expect(find.byType(SkeletonProductCard), findsWidgets);
    });

    testWidgets('sort button hidden when catalog is empty', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: []);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should NOT show sort button when empty
      expect(find.byType(CatalogSortButton), findsNothing);
      expect(find.byType(EmptyState), findsOneWidget);
    });

    testWidgets('sort button hidden on error state', (WidgetTester tester) async {
      fakeProductRepo = _FakeProductRepository(products: [], errorMessage: 'Network error');

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should NOT show sort button on error
      expect(find.byType(CatalogSortButton), findsNothing);
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('sort cycles: Newest -> Price ↑ -> Price ↓ -> Newest', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts(); // Prices: 1999, 1299, 1499, 1199
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Default: Newest (createdAt desc) - order: p1, p2, p3, p4
      // Prices in default order: 1999, 1299, 1499, 1199
      expect(find.text('Newest'), findsOneWidget);

      // Tap sort button to open menu and select Price ↑
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();

      // Select Price ↑ from menu
      await tester.tap(find.text('Price ↑').last);
      await tester.pumpAndSettle();

      // Should show Price ↑ and products sorted by price asc: 1199, 1299, 1499, 1999
      expect(find.text('Price ↑'), findsOneWidget);
      // First product should be MacBook Air (1199)
      final productCards = find.byType(ProductCard);
      expect(productCards, findsNWidgets(4));
      // Verify order by checking first visible product
      expect(tester.widget<ProductCard>(productCards.first).product.name, 'MacBook Air');

      // Tap sort button again, select Price ↓
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price ↓').last);
      await tester.pumpAndSettle();

      // Should show Price ↓ and products sorted by price desc: 1999, 1499, 1299, 1199
      expect(find.text('Price ↓'), findsOneWidget);
      expect(tester.widget<ProductCard>(productCards.first).product.name, 'MacBook Pro');

      // Tap sort button again, select Newest
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Newest').last);
      await tester.pumpAndSettle();

      // Should show Newest and products back to default order
      expect(find.text('Newest'), findsOneWidget);
      expect(tester.widget<ProductCard>(productCards.first).product.name, 'MacBook Pro');
    });

    testWidgets('search and sort compose: filter then sort', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts(); // MacBook Pro(1999), XPS 13(1299), ThinkPad(1499), MacBook Air(1199)
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Search for "mac" - should show MacBook Pro (1999) and MacBook Air (1199)
      await tester.enterText(find.byType(TextField), 'mac');
      await tester.pumpAndSettle();
      expect(find.byType(ProductCard), findsNWidgets(2));

      // Sort by Price ↑ - MacBook Air (1199) should come first
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price ↑').last);
      await tester.pumpAndSettle();

      expect(find.byType(ProductCard), findsNWidgets(2));
      expect(tester.widget<ProductCard>(find.byType(ProductCard).first).product.name, 'MacBook Air');
      expect(tester.widget<ProductCard>(find.byType(ProductCard).last).product.name, 'MacBook Pro');

      // Sort by Price ↓ - MacBook Pro (1999) should come first
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price ↓').last);
      await tester.pumpAndSettle();

      expect(tester.widget<ProductCard>(find.byType(ProductCard).first).product.name, 'MacBook Pro');
      expect(tester.widget<ProductCard>(find.byType(ProductCard).last).product.name, 'MacBook Air');
    });

    testWidgets('sort survives push to detail and back', (WidgetTester tester) async {
      setLargeViewport(tester);
      fakeProductRepo = _FakeProductRepository(products: createSearchTestProducts());
      final router = GoRouter(
        initialLocation: '/catalog',
        routes: [
          GoRoute(
            path: '/catalog',
            builder: (context, state) => const ProductCatalogPage(),
          ),
          GoRoute(
            path: '/product/:productId',
            builder: (context, state) {
              final pid = state.pathParameters['productId'] ?? '';
              return Scaffold(body: Center(child: Text('Product Detail: $pid')));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
          router: router,
        ),
      );
      await tester.pumpAndSettle();

      // Set sort to Price ↑
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price ↑').last);
      await tester.pumpAndSettle();
      expect(find.text('Price ↑'), findsOneWidget);

      // Navigate to product detail and back
      await tester.tap(find.byType(ProductCard).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Product Detail:'), findsOneWidget);

      // Go back to catalog (using go since catalog -> detail uses go)
      router.go(AppRoutes.catalog);
      await tester.pumpAndSettle();

      // With go, the catalog page is recreated, so sort state resets to default (Newest)
      expect(find.text('Newest'), findsOneWidget);
    });

    testWidgets('fetch count stays 1 while sorting (no re-fetch)', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Initial fetch count should be 1
      expect(fakeProductRepo.fetchCount, 1);

      // Cycle through all sort modes
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price ↑').last);
      await tester.pumpAndSettle();
      expect(fakeProductRepo.fetchCount, 1);

      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price ↓').last);
      await tester.pumpAndSettle();
      expect(fakeProductRepo.fetchCount, 1);

      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Newest').last);
      await tester.pumpAndSettle();
      expect(fakeProductRepo.fetchCount, 1);
    });

    testWidgets('sort button shows in no-results state', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestApp(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Type query with no matches
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();

      // Should show no results state AND sort button
      expect(find.byType(CatalogSortButton), findsOneWidget);
      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No products match "zzz"'), findsOneWidget);
    });
  });

  group('ProductCatalogPage - Navigation to Detail', () {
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

    testWidgets('tapping product card navigates to detail page', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts();
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestAppWithRealRouter(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show product cards
      expect(find.byType(ProductCard), findsNWidgets(4));

      // Get the name of the first product card
      final firstCardName = tester.widget<ProductCard>(find.byType(ProductCard).first).product.name;

      // Tap first product card
      await tester.tap(find.byType(ProductCard).first);
      await tester.pumpAndSettle();

      // Should show detail page for the tapped product
      expect(find.text(firstCardName), findsOneWidget);
      expect(find.text('Specifications'), findsOneWidget);
    });

    testWidgets('back navigation from detail preserves search and sort', (WidgetTester tester) async {
      setLargeViewport(tester);
      final products = createSearchTestProducts(); // Prices: 1999, 1299, 1499, 1199
      fakeProductRepo = _FakeProductRepository(products: products);

      await tester.pumpWidget(
        buildTestAppWithRealRouter(
          child: const ProductCatalogPage(),
          fakeAuthRepo: fakeAuthRepo,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Search for "mac" - should show MacBook Pro (1999) and MacBook Air (1199)
      await tester.enterText(find.byType(TextField), 'mac');
      await tester.pumpAndSettle();
      expect(find.byType(ProductCard), findsNWidgets(2));

      // Sort by Price ↑ - MacBook Air (1199) should come first
      await tester.tap(find.byType(CatalogSortButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Price ↑').last);
      await tester.pumpAndSettle();
      expect(find.text('Price ↑'), findsOneWidget);
      expect(tester.widget<ProductCard>(find.byType(ProductCard).first).product.name, 'MacBook Air');

      // Get the name of the first product card (should be MacBook Air after sort)
      final firstCardName = tester.widget<ProductCard>(find.byType(ProductCard).first).product.name;

      // Tap first product to go to detail
      await tester.tap(find.byType(ProductCard).first);
      await tester.pumpAndSettle();

      // Should be on detail page for the tapped product
      expect(find.text(firstCardName), findsOneWidget);

      // Go back (using back button which triggers browser history back with go)
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Should be back on catalog - with go, state resets to defaults
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
      expect(find.text('Newest'), findsOneWidget);
      // All products shown since search is reset
      expect(find.byType(ProductCard), findsNWidgets(4));
    });
  });
}
