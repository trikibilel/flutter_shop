/// Tests for the app router's auth-based redirect logic.
///
/// Covers the redirect matrix from Story 1.5:
/// - Unauthenticated public routes allowed
/// - Unauthenticated guarded routes redirect to login with returnTo
/// - Authenticated customer blocked from admin routes
/// - Authenticated admin allowed on admin routes
/// - Cold start with restored session routes correctly
/// - Logout from guarded route redirects to login with returnTo
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show User, UserInfo, IdTokenResult, PhoneAuthCredential, AuthCredential, MultiFactor,
         ActionCodeSettings, UserCredential, AuthProvider, ConfirmationResult, RecaptchaVerifier,
         UserMetadata;
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/models/product.dart' show Product, ProductSpecs;
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

// Fake AuthRepository for testing
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({
    this.currentUserValue,
    this.currentAppUserValue,
    this.getCurrentUserResult,
  }) : _streamController = StreamController<User?>.broadcast() {
    _currentUser = currentUserValue;
    if (_currentUser != null) {
      _streamController.add(_currentUser);
    }
  }

  final StreamController<User?> _streamController;
  User? _currentUser;
  User? currentUserValue;
  AppUser? currentAppUserValue;
  Future<AppUser?> Function()? getCurrentUserResult;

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
    throw UnimplementedError('signIn not implemented in fake');
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _streamController.add(null);
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    if (getCurrentUserResult != null) {
      return getCurrentUserResult!();
    }
    return currentAppUserValue;
  }

  void dispose() {
    _streamController.close();
  }
}

// Fake ProductRepository for testing
class _FakeProductRepository implements ProductRepositoryInterface {
  _FakeProductRepository({
    this.products = const [],
    this.errorMessage,
    this.loading = false,
  }) : _streamController = StreamController<List<Product>>.broadcast() {
    _streamController.onListen = () {
      if (products != null) {
        _streamController.add(products!);
      }
      if (errorMessage != null) {
        _streamController.addError(errorMessage!);
      }
    };
  }

  final StreamController<List<Product>> _streamController;
  List<Product> products;
  String? errorMessage;
  bool loading;
  int fetchCount = 0;

  @override
  Stream<List<Product>> get productsStream => _streamController.stream;

  @override
  bool get isLoading => loading;

  @override
  String? get error => errorMessage;

  @override
  Future<List<Product>> fetchProducts() async {
    fetchCount++;
    return products;
  }

  @override
  Future<List<Product>> refreshProducts() async {
    fetchCount++;
    return products;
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
      [ActionCodeSettings? actionCodeSettings]) async => throw UnimplementedError();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is _MockUser && other.mockUid == mockUid;

  @override
  int get hashCode => mockUid.hashCode;
}

// Helper to create AppUser for testing
AppUser _makeAppUser({
  String uid = 'test-uid',
  String role = 'customer',
  String email = 'test@example.com',
  String name = 'Test User',
}) {
  return AppUser(
    uid: uid,
    email: email,
    name: name,
    role: role,
    createdAt: Timestamp.now(),
  );
}

// Helper to build the test app with router
Widget buildTestApp({
  required GoRouter router,
  required _FakeAuthRepository fakeRepo,
  required AuthController authController,
  required _FakeProductRepository fakeProductRepo,
  Widget? child,
}) {
  return MaterialApp.router(
    theme: buildAppTheme(),
    routerConfig: router,
    builder: (context, child) {
      return MultiProvider(
        providers: [
          Provider<AuthRepositoryInterface>.value(value: fakeRepo),
          Provider<ProductRepositoryInterface>.value(value: fakeProductRepo),
          ChangeNotifierProvider<AuthController>.value(value: authController),
          ChangeNotifierProvider<CartController>(
            create: (_) => CartController(),
          ),
        ],
        child: child ?? const SizedBox(),
      );
    },
  );
}

void main() {
  group('AppRouter auth redirect', () {
    late _FakeAuthRepository fakeRepo;
    late AuthController authController;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
      authController = AuthController(repository: fakeRepo);
    });

    tearDown(() {
      authController.dispose();
      fakeRepo.dispose();
    });

    testWidgets('unauthenticated user can access catalog', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should be on catalog page
      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
      expect(find.text('Test Product'), findsOneWidget);
    });

    testWidgets('unauthenticated user can access login page', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to login
      router.go('/login');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/login');
    });

    testWidgets('unauthenticated user can access register page', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/register');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/register');
    });

    testWidgets('unauthenticated user redirected from checkout to login with returnTo', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/checkout');
      await tester.pumpAndSettle();

      final uri = router.routerDelegate.currentConfiguration.uri;
      expect(uri.path, '/login');
      expect(uri.queryParameters['returnTo'], '/checkout');
    });

    testWidgets('unauthenticated user redirected from orders to login with returnTo', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/orders');
      await tester.pumpAndSettle();

      final uri = router.routerDelegate.currentConfiguration.uri;
      expect(uri.path, '/login');
      expect(uri.queryParameters['returnTo'], '/orders');
    });

    testWidgets('unauthenticated user redirected from admin to login with returnTo', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/admin');
      await tester.pumpAndSettle();

      final uri = router.routerDelegate.currentConfiguration.uri;
      expect(uri.path, '/login');
      expect(uri.queryParameters['returnTo'], '/admin');
    });

    testWidgets('login page with returnTo parameter is accessible', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to login with returnTo
      router.go('/login?returnTo=%2Fcheckout');
      await tester.pumpAndSettle();

      final uri = router.routerDelegate.currentConfiguration.uri;
      expect(uri.path, '/login');
      expect(uri.queryParameters['returnTo'], '/checkout');
    });

    testWidgets('authenticated customer can access catalog', (WidgetTester tester) async {
      final customerUser = _MockUser(mockUid: 'customer-uid', mockEmail: 'customer@example.com');
      final customerAppUser = _makeAppUser(uid: 'customer-uid', role: 'customer');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: customerUser,
        currentAppUserValue: customerAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/catalog');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
    });

    testWidgets('authenticated customer redirected from admin to catalog', (WidgetTester tester) async {
      final customerUser = _MockUser(mockUid: 'customer-uid', mockEmail: 'customer@example.com');
      final customerAppUser = _makeAppUser(uid: 'customer-uid', role: 'customer');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: customerUser,
        currentAppUserValue: customerAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/admin');
      await tester.pumpAndSettle();

      // Should redirect to catalog, not crash
      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
    });

    testWidgets('authenticated customer can access checkout and orders', (WidgetTester tester) async {
      final customerUser = _MockUser(mockUid: 'customer-uid', mockEmail: 'customer@example.com');
      final customerAppUser = _makeAppUser(uid: 'customer-uid', role: 'customer');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: customerUser,
        currentAppUserValue: customerAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Access checkout
      router.go('/checkout');
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/checkout');
      expect(find.text('Checkout Page'), findsOneWidget);

      // Access orders
      router.go('/orders');
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/orders');
      expect(find.text('Orders Page'), findsOneWidget);
    });

    testWidgets('authenticated admin can access admin route', (WidgetTester tester) async {
      final adminUser = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@example.com');
      final adminAppUser = _makeAppUser(uid: 'admin-uid', role: 'admin');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: adminUser,
        currentAppUserValue: adminAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/admin');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/admin');
      expect(find.text('Admin'), findsOneWidget); // AppBar title
      expect(find.text('Products'), findsOneWidget); // Action button
    });

    testWidgets('authenticated admin can access catalog', (WidgetTester tester) async {
      final adminUser = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@example.com');
      final adminAppUser = _makeAppUser(uid: 'admin-uid', role: 'admin');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: adminUser,
        currentAppUserValue: adminAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/catalog');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
    });

    testWidgets('authenticated admin can access checkout', (WidgetTester tester) async {
      final adminUser = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@example.com');
      final adminAppUser = _makeAppUser(uid: 'admin-uid', role: 'admin');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: adminUser,
        currentAppUserValue: adminAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/checkout');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/checkout');
    });

    testWidgets('authenticated admin can access orders', (WidgetTester tester) async {
      final adminUser = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@example.com');
      final adminAppUser = _makeAppUser(uid: 'admin-uid', role: 'admin');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: adminUser,
        currentAppUserValue: adminAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/orders');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/orders');
    });

    testWidgets('cold start with restored customer session routes to catalog', (WidgetTester tester) async {
      final customerUser = _MockUser(mockUid: 'customer-uid', mockEmail: 'customer@example.com');
      final customerAppUser = _makeAppUser(uid: 'customer-uid', role: 'customer');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: customerUser,
        currentAppUserValue: customerAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should route to catalog (not splash, not login)
      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
    });

    testWidgets('cold start with restored admin session routes to catalog', (WidgetTester tester) async {
      final adminUser = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@example.com');
      final adminAppUser = _makeAppUser(uid: 'admin-uid', role: 'admin');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: adminUser,
        currentAppUserValue: adminAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should route to catalog (not splash, not login)
      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
    });

    testWidgets('cold start with no session routes to catalog as guest', (WidgetTester tester) async {
      fakeRepo = _FakeAuthRepository(currentUserValue: null);
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should route to catalog as guest
      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
      expect(find.text('Test Product'), findsOneWidget);
    });

    testWidgets('role fetch failure fails closed to customer and blocks admin', (WidgetTester tester) async {
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@example.com');
      // getCurrentUserResult is null and no currentAppUserValue provided — simulates fetch failure
      fakeRepo = _FakeAuthRepository(
        currentUserValue: user,
        currentAppUserValue: null,
        getCurrentUserResult: () async => null,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/admin');
      await tester.pumpAndSettle();

      // Should fail closed to customer and redirect to catalog
      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
    });

    testWidgets('logout from guarded route redirects to login with returnTo', (WidgetTester tester) async {
      final customerUser = _MockUser(mockUid: 'customer-uid', mockEmail: 'customer@example.com');
      final customerAppUser = _makeAppUser(uid: 'customer-uid', role: 'customer');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: customerUser,
        currentAppUserValue: customerAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Go to checkout (guarded route)
      router.go('/checkout');
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/checkout');

      // Sign out directly via AuthController
      await authController.signOut();
      await tester.pumpAndSettle();

      // Should be redirected to login with returnTo=/checkout
      final uri = router.routerDelegate.currentConfiguration.uri;
      expect(uri.path, '/login');
      expect(uri.queryParameters['returnTo'], '/checkout');
    });

    testWidgets('logout from admin redirects to login with returnTo', (WidgetTester tester) async {
      final adminUser = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@example.com');
      final adminAppUser = _makeAppUser(uid: 'admin-uid', role: 'admin');

      fakeRepo = _FakeAuthRepository(
        currentUserValue: adminUser,
        currentAppUserValue: adminAppUser,
      );
      authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController);

      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeRepo: fakeRepo,
          authController: authController,
          fakeProductRepo: _FakeProductRepository(
            products: [
              Product(
                id: 'test-1',
                name: 'Test Product',
                brand: 'TestBrand',
                category: 'Laptop',
                price: 1299.0,
                imageUrl: null,
                stock: 10,
                specs: const ProductSpecs(),
                createdAt: Timestamp.now(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.go('/admin');
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/admin');

      // Sign out
      await authController.signOut();
      await tester.pumpAndSettle();

      final uri = router.routerDelegate.currentConfiguration.uri;
      expect(uri.path, '/login');
      expect(uri.queryParameters['returnTo'], '/admin');
    });
  });

  group('AppRoutes constants', () {
    test('public routes are correctly identified', () {
      expect(AppRoutes.isPublicRoute(AppRoutes.splash), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.catalog), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.login), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.register), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.checkout), isFalse);
      expect(AppRoutes.isPublicRoute(AppRoutes.orders), isFalse);
      expect(AppRoutes.isPublicRoute(AppRoutes.admin), isFalse);
    });

    test('guarded routes are correctly identified', () {
      expect(AppRoutes.isGuardedRoute(AppRoutes.checkout), isTrue);
      expect(AppRoutes.isGuardedRoute(AppRoutes.orders), isTrue);
      expect(AppRoutes.isGuardedRoute(AppRoutes.admin), isTrue);
      expect(AppRoutes.isGuardedRoute(AppRoutes.catalog), isFalse);
      expect(AppRoutes.isGuardedRoute(AppRoutes.login), isFalse);
    });

    test('admin routes are correctly identified', () {
      expect(AppRoutes.isAdminRoute(AppRoutes.admin), isTrue);
      expect(AppRoutes.isAdminRoute(AppRoutes.checkout), isFalse);
      expect(AppRoutes.isAdminRoute(AppRoutes.orders), isFalse);
    });
  });
}