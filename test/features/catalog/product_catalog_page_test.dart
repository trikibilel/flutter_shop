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
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/models/product.dart' show Product, ProductSpecs;
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/features/catalog/widgets/skeleton_product_card.dart';
import 'package:flutter_shop/features/catalog/widgets/product_card.dart';
import 'package:flutter_shop/features/catalog/widgets/stock_indicator.dart';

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
class _FakeProductRepository implements ProductRepositoryInterface {
  _FakeProductRepository({
    this.products,
    this.errorMessage,
    this.loading = false,
  }) : _streamController = StreamController<List<Product>>.broadcast() {
    _streamController.onListen = () {
      // Emit current products when a new listener subscribes
      if (products != null) {
        _streamController.add(products!);
      }
      if (errorMessage != null) {
        _streamController.addError(errorMessage!);
      }
    };
  }

  final StreamController<List<Product>> _streamController;
  List<Product>? products;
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
    if (products != null) return products!;
    return [];
  }

  @override
  Future<List<Product>> refreshProducts() async {
    fetchCount++;
    if (products != null) return products!;
    return [];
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
      Provider<ProductRepositoryInterface>.value(value: fakeProductRepo),
      ChangeNotifierProvider<AuthController>(
        create: (context) => AuthController(repository: fakeAuthRepo),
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
}