/// Widget tests for [AdminProductsPage].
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
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter_shop/features/admin/admin_products_page.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/routing/app_router.dart' show createAppRouter;
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface, SeedResult;
import 'package:flutter_shop/data/models/product.dart' show Product, ProductSpecs;
import 'package:flutter_shop/core/theme/app_theme.dart';

// Fake AuthRepository for testing
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({
    this.initialUser,
    this.appUserValue,
  }) : _streamController = StreamController<User?>.broadcast() {
    _currentUser = initialUser;
    if (initialUser != null) {
      _streamController.add(_currentUser);
    }
  }

  final StreamController<User?> _streamController;
  User? initialUser;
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
    throw UnimplementedError('signIn not implemented in fake');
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
    this.products = const [],
    this.errorMessage,
    this.loading = false,
    this.shouldFailDelete = false,
  }) : _streamController = StreamController<List<Product>>.broadcast() {
    _streamController.onListen = () {
      if (products != null) {
        _streamController.add(products!);
      }
    };
  }

  final StreamController<List<Product>> _streamController;
  List<Product>? products;
  String? errorMessage;
  bool loading;
  bool shouldFailDelete;
  int fetchCount = 0;
  int deleteCount = 0;
  String? lastDeletedProductId;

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
    throw UnimplementedError('addProduct not needed for this test');
  }

  @override
  Future<void> updateProduct(Product product) async {
    throw UnimplementedError('updateProduct not needed for this test');
  }

  @override
  Future<void> deleteProduct(String productId) async {
    deleteCount++;
    lastDeletedProductId = productId;
    if (shouldFailDelete) {
      throw Exception('Delete failed');
    }
    if (products != null) {
      products = products!.where((p) => p.id != productId).toList();
      _streamController.add(products!);
    }
  }

  @override
  Future<SeedResult> seedDemoProducts() async {
    return const SeedResult(added: 0, skipped: 0, errors: []);
  }

  void dispose() {
    _streamController.close();
  }
}

// Minimal User implementation for testing
class _MockUser implements User {
  _MockUser({this.mockUid = 'test-uid', this.mockEmail = 'admin@example.com'});

  final String mockUid;
  final String mockEmail;

  @override
  String get uid => mockUid;

  @override
  String get email => mockEmail;

  @override
  String get displayName => 'Admin User';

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
}

// Helper to create AppUser for testing
AppUser _makeAppUser({
  required String uid,
  required String role,
  String email = 'admin@example.com',
  String name = 'Admin User',
}) {
  return AppUser(
    uid: uid,
    email: email,
    name: name,
    role: role,
    createdAt: Timestamp.now(),
  );
}

// Helper to create Product for testing
Product _makeProduct({
  required String id,
  required String name,
  String brand = 'TestBrand',
  String category = 'Laptop',
  num price = 1000,
  int stock = 10,
  String? imageUrl,
  ProductSpecs? specs,
}) {
  return Product(
    id: id,
    name: name,
    brand: brand,
    category: category,
    price: price,
    imageUrl: imageUrl,
    stock: stock,
    specs: specs ?? const ProductSpecs(),
    createdAt: Timestamp.now(),
  );
}

// Helper to build the test app with router and providers
Widget buildTestApp({
  required GoRouter router,
  required _FakeAuthRepository fakeAuthRepo,
  required AuthController authController,
  required _FakeProductRepository fakeProductRepo,
}) {
  return MaterialApp.router(
    theme: buildAppTheme(),
    routerConfig: router,
    builder: (context, child) {
      return MultiProvider(
        providers: [
          Provider<AuthRepositoryInterface>.value(value: fakeAuthRepo),
          ChangeNotifierProvider<ProductRepositoryInterface>.value(value: fakeProductRepo),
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
  group('AdminProductsPage', () {
    late _FakeAuthRepository fakeAuthRepo;
    late _FakeProductRepository fakeProductRepo;
    late AuthController authController;
    late GoRouter router;

    setUp(() {
      fakeAuthRepo = _FakeAuthRepository(
        initialUser: _MockUser(),
        appUserValue: _makeAppUser(uid: 'test-uid', role: 'admin'),
      );
      fakeProductRepo = _FakeProductRepository();
      authController = AuthController(repository: fakeAuthRepo);
      router = createAppRouter(authController: authController);
    });

    tearDown(() {
      fakeAuthRepo.dispose();
      fakeProductRepo.dispose();
      authController.dispose();
    });

    Future<void> pumpAdminProductsPage(WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeAuthRepo: fakeAuthRepo,
          authController: authController,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();
      router.go('/admin/products');
      await tester.pumpAndSettle();
    }

    group('Product list rendering', () {
      testWidgets('renders loading state initially', (tester) async {
        // Create a fresh repo with loading=true for this test
        final loadingRepo = _FakeProductRepository(loading: true);
        await tester.pumpWidget(
          buildTestApp(
            router: router,
            fakeAuthRepo: fakeAuthRepo,
            authController: authController,
            fakeProductRepo: loadingRepo,
          ),
        );
        await tester.pumpAndSettle();
        router.go('/admin/products');
        await tester.pump(); // Just pump, not pumpAndSettle (loading never completes)

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        loadingRepo.dispose();
      });

      testWidgets('renders product list with data', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: '1', name: 'Laptop Pro', brand: 'Dell', price: 1299.99, stock: 5),
          _makeProduct(id: '2', name: 'Desktop Mini', brand: 'HP', price: 899.50, stock: 10),
        ];
        await pumpAdminProductsPage(tester);

        // Verify products are displayed
        expect(find.text('Laptop Pro'), findsOneWidget);
        expect(find.text('Dell'), findsOneWidget);
        expect(find.text('Desktop Mini'), findsOneWidget);
        expect(find.text('HP'), findsOneWidget);

        // Verify prices
        expect(find.textContaining('1299.99'), findsOneWidget);
        expect(find.textContaining('899.50'), findsOneWidget);

        // Verify stock
        expect(find.text('Stock: 5'), findsOneWidget);
        expect(find.text('Stock: 10'), findsOneWidget);

        // Verify edit/delete buttons
        expect(find.byIcon(Icons.edit_outlined), findsNWidgets(2));
        expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
      });

      testWidgets('renders empty state when no products', (tester) async {
        fakeProductRepo.products = [];
        // Ensure stream emits the empty list
        await fakeProductRepo.fetchProducts();
        await pumpAdminProductsPage(tester);

        expect(find.text('No products yet'), findsOneWidget);
        expect(find.text('Add your first product to get started.'), findsOneWidget);
        // Find the Add Product button in the empty state (not the FAB)
        expect(find.widgetWithText(AppButton, 'Add Product'), findsOneWidget);
      });

      testWidgets('shows out of stock for zero stock products', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: '1', name: 'Out of Stock Item', stock: 0),
        ];
        await pumpAdminProductsPage(tester);

        expect(find.text('Out of Stock'), findsOneWidget);
      });

      testWidgets('shows product initial when no image', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: '1', name: 'Test Product', imageUrl: null),
        ];
        await pumpAdminProductsPage(tester);

        // The initial 'T' should be shown as placeholder
        expect(find.text('T'), findsWidgets);
      });
    });

    group('Edit navigation', () {
      testWidgets('navigates to edit form when edit button tapped', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'product-123', name: 'Test Laptop'),
        ];
        await pumpAdminProductsPage(tester);

        // Tap first edit button
        await tester.tap(find.byIcon(Icons.edit_outlined).first);
        await tester.pumpAndSettle();

        // Should navigate to edit page
        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products/product-123/edit');
      });
    });

    group('Delete functionality', () {
      testWidgets('shows confirmation dialog when delete button tapped', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'product-123', name: 'Test Laptop'),
        ];
        await pumpAdminProductsPage(tester);

        // Tap first delete button
        await tester.tap(find.byIcon(Icons.delete_outline).first);
        await tester.pumpAndSettle(); // Wait for dialog animation

        // Should show confirmation dialog
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Delete Product'), findsOneWidget);
        expect(find.text('Delete "Test Laptop"? This action cannot be undone.'), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);
      });

      testWidgets('calls repository.deleteProduct on confirmation', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'product-123', name: 'Test Laptop'),
        ];
        await pumpAdminProductsPage(tester);

        // Tap delete button
        await tester.tap(find.byIcon(Icons.delete_outline).first);
        await tester.pumpAndSettle();

        // Confirm deletion
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        // Verify repository was called
        expect(fakeProductRepo.deleteCount, 1);
        expect(fakeProductRepo.lastDeletedProductId, 'product-123');
      });

      testWidgets('shows success snackbar after delete', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'product-123', name: 'Test Laptop'),
        ];
        await pumpAdminProductsPage(tester);

        // Tap delete and confirm
        await tester.tap(find.byIcon(Icons.delete_outline).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        // Should show success snackbar
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.text('Product deleted'), findsOneWidget);
      });

      testWidgets('shows error snackbar and stays on page on delete failure', (tester) async {
        fakeProductRepo.shouldFailDelete = true;
        fakeProductRepo.products = [
          _makeProduct(id: 'product-123', name: 'Test Laptop'),
        ];
        await pumpAdminProductsPage(tester);

        // Tap delete and confirm
        await tester.tap(find.byIcon(Icons.delete_outline).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        // Should show error snackbar
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.textContaining('Failed to delete product'), findsWidgets);

        // Should stay on products page
        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products');
      });

      testWidgets('cancels delete when Cancel tapped', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'product-123', name: 'Test Laptop'),
        ];
        await pumpAdminProductsPage(tester);

        // Tap delete button
        await tester.tap(find.byIcon(Icons.delete_outline).first);
        await tester.pumpAndSettle();

        // Tap Cancel
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        // Should not call delete
        expect(fakeProductRepo.deleteCount, 0);

        // Should stay on products page
        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products');
      });
    });

    group('Error state', () {
      testWidgets('shows error state when stream has error', (tester) async {
        fakeProductRepo.errorMessage = 'Network error';
        await pumpAdminProductsPage(tester);

        expect(find.text('Failed to load products'), findsOneWidget);
        expect(find.text('Network error'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      });

      testWidgets('refresh button triggers refreshProducts', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: '1', name: 'Test'),
        ];
        await pumpAdminProductsPage(tester);

        // Tap refresh button in app bar
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pumpAndSettle();

        expect(fakeProductRepo.fetchCount, greaterThanOrEqualTo(1));
      });
    });

    group('Admin-only access', () {
      testWidgets('redirects customer to login with returnTo', (tester) async {
        final customerAuthRepo = _FakeAuthRepository(
          initialUser: _MockUser(mockUid: 'customer-uid', mockEmail: 'customer@example.com'),
          appUserValue: _makeAppUser(uid: 'customer-uid', role: 'customer', email: 'customer@example.com'),
        );
        final customerAuthController = AuthController(repository: customerAuthRepo);
        final customerRouter = createAppRouter(authController: customerAuthController);

        await tester.pumpWidget(
          buildTestApp(
            router: customerRouter,
            fakeAuthRepo: customerAuthRepo,
            authController: customerAuthController,
            fakeProductRepo: _FakeProductRepository(),
          ),
        );
        await tester.pumpAndSettle();
        customerRouter.go('/admin/products');
        await tester.pumpAndSettle();

        // Should redirect to login with returnTo
        final location = customerRouter.routerDelegate.currentConfiguration.uri.toString();
        expect(location, contains('/login?returnTo='));
        expect(location, contains('%2Fadmin%2Fproducts'));

        customerAuthRepo.dispose();
        customerAuthController.dispose();
      });

      testWidgets('redirects unauthenticated user to login with returnTo', (tester) async {
        final unauthAuthRepo = _FakeAuthRepository();
        final unauthAuthController = AuthController(repository: unauthAuthRepo);
        final unauthRouter = createAppRouter(authController: unauthAuthController);

        await tester.pumpWidget(
          buildTestApp(
            router: unauthRouter,
            fakeAuthRepo: unauthAuthRepo,
            authController: unauthAuthController,
            fakeProductRepo: _FakeProductRepository(),
          ),
        );
        await tester.pumpAndSettle();
        unauthRouter.go('/admin/products');
        await tester.pumpAndSettle();

        final location = unauthRouter.routerDelegate.currentConfiguration.uri.toString();
        expect(location, contains('/login?returnTo='));
        expect(location, contains('%2Fadmin%2Fproducts'));

        unauthAuthRepo.dispose();
        unauthAuthController.dispose();
      });
    });

    group('Floating action button', () {
      testWidgets('FAB navigates to new product form', (tester) async {
        fakeProductRepo.products = [];
        await pumpAdminProductsPage(tester);

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products/new');
      });
    });

    group('Add Product button in empty state', () {
      testWidgets('navigates to new product form', (tester) async {
        fakeProductRepo.products = [];
        await fakeProductRepo.fetchProducts();
        await pumpAdminProductsPage(tester);

        // Tap the AppButton in empty state (not the FAB)
        await tester.tap(find.widgetWithText(AppButton, 'Add Product'));
        await tester.pumpAndSettle();

        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products/new');
      });
    });
  });
}