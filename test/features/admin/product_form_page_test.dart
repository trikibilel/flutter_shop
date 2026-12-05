/// Widget tests for [ProductFormPage].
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
import 'package:flutter_shop/features/admin/product_form_page.dart';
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

/// Sets a larger viewport for tests that need more vertical space (form is long).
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
    this.shouldFailAdd = false,
    this.shouldFailUpdate = false,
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
  bool shouldFailAdd;
  bool shouldFailUpdate;
  int fetchCount = 0;
  int addCount = 0;
  int updateCount = 0;
  Product? lastAddedProduct;
  Product? lastUpdatedProduct;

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
    addCount++;
    lastAddedProduct = product;
    if (shouldFailAdd) {
      throw Exception('Failed to add product. Please try again.');
    }
    // Simulate Firestore assigning an ID
    final newProduct = product.copyWith(id: 'new-product-id');
    if (products != null) {
      products = [newProduct, ...products!];
      _streamController.add(products!);
    }
  }

  @override
  Future<void> updateProduct(Product product) async {
    updateCount++;
    lastUpdatedProduct = product;
    if (shouldFailUpdate) {
      throw Exception('Failed to update product. Please try again.');
    }
    if (products != null) {
      products = products!.map((p) => p.id == product.id ? product : p).toList();
      _streamController.add(products!);
    }
  }

  @override
  Future<void> deleteProduct(String productId) async {
    throw UnimplementedError('deleteProduct not implemented in fake');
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
  group('ProductFormPage', () {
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

    Future<void> pumpProductFormPage(WidgetTester tester, {String? productId}) async {
      setLargeViewport(tester);
      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeAuthRepo: fakeAuthRepo,
          authController: authController,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      await tester.pumpAndSettle();
      final route = productId != null ? '/admin/products/$productId/edit' : '/admin/products/new';
      router.go(route);
      await tester.pumpAndSettle();
      // In edit mode, wait for product loading to complete
      if (productId != null) {
        await tester.pumpAndSettle();
      }
    }

    group('Create mode (/admin/products/new)', () {
      testWidgets('renders form with all fields', (tester) async {
        await pumpProductFormPage(tester);

        // Verify title
        expect(find.text('Add Product'), findsOneWidget);

        // Verify required fields
        expect(find.text('Name'), findsOneWidget);
        expect(find.text('Brand'), findsOneWidget);
        expect(find.text('Category'), findsOneWidget);
        expect(find.text('Price (TND)'), findsOneWidget);
        expect(find.text('Stock'), findsOneWidget);

        // Verify optional fields
        expect(find.text('Product Image'), findsOneWidget);
        expect(find.text('CPU'), findsOneWidget);
        expect(find.text('RAM'), findsOneWidget);
        expect(find.text('Storage'), findsOneWidget);
        expect(find.text('GPU'), findsOneWidget);
        expect(find.text('Battery'), findsOneWidget);

        // Verify save button
        expect(find.text('Save Product'), findsOneWidget);

        // Verify back button
        expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      });

      testWidgets('shows validation errors for empty required fields', (tester) async {
        await pumpProductFormPage(tester);

        // Tap save without filling anything
        await tester.tap(find.text('Save Product'));
        await tester.pumpAndSettle();

        // Should show validation errors
        expect(find.text('Name is required'), findsOneWidget);
        expect(find.text('This field is required'), findsWidgets); // Brand, Category
        expect(find.text('Price is required'), findsOneWidget);
        expect(find.text('Stock is required'), findsOneWidget);
      });

      testWidgets('shows validation error for invalid price', (tester) async {
        await pumpProductFormPage(tester);

        // Fill name, brand, category, but invalid price
        await tester.enterText(find.byKey(const Key('product_form_name')), 'Test Product');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'TestBrand');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), 'invalid');
        await tester.enterText(find.byKey(const Key('product_form_stock')), '10');

        await tester.tap(find.text('Save Product'));
        await tester.pumpAndSettle();

        expect(find.text('Price must be a positive number'), findsOneWidget);
      });

      testWidgets('shows validation error for negative price', (tester) async {
        await pumpProductFormPage(tester);

        await tester.enterText(find.byKey(const Key('product_form_name')), 'Test Product');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'TestBrand');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), '-100');
        await tester.enterText(find.byKey(const Key('product_form_stock')), '10');

        await tester.tap(find.text('Save Product'));
        await tester.pumpAndSettle();

        expect(find.text('Price must be a positive number'), findsOneWidget);
      });

      testWidgets('shows validation error for invalid stock', (tester) async {
        await pumpProductFormPage(tester);

        await tester.enterText(find.byKey(const Key('product_form_name')), 'Test Product');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'TestBrand');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), '1000');
        await tester.enterText(find.byKey(const Key('product_form_stock')), 'invalid');

        await tester.tap(find.text('Save Product'));
        await tester.pumpAndSettle();

        expect(find.text('Stock must be a non-negative integer'), findsOneWidget);
      });

      testWidgets('shows validation error for negative stock', (tester) async {
        await pumpProductFormPage(tester);

        await tester.enterText(find.byKey(const Key('product_form_name')), 'Test Product');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'TestBrand');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), '1000');
        await tester.enterText(find.byKey(const Key('product_form_stock')), '-5');

        await tester.tap(find.text('Save Product'));
        await tester.pumpAndSettle();

        expect(find.text('Stock must be a non-negative integer'), findsOneWidget);
      });

      testWidgets('calls repository.addProduct on valid form submission', (tester) async {
        await pumpProductFormPage(tester);

        // Fill all required fields with valid data
        await tester.enterText(find.byKey(const Key('product_form_name')), 'Test Laptop');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'Dell');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), '1299.99');
        await tester.enterText(find.byKey(const Key('product_form_stock')), '10');

        // Fill optional spec fields
        await tester.enterText(find.byKey(const Key('product_form_cpu')), 'Intel Core i7');
        await tester.enterText(find.byKey(const Key('product_form_ram')), '16GB');
        await tester.enterText(find.byKey(const Key('product_form_storage')), '512GB SSD');
        await tester.enterText(find.byKey(const Key('product_form_gpu')), 'RTX 4060');
        await tester.enterText(find.byKey(const Key('product_form_battery')), '90Wh');

        await tester.tap(find.text('Save Product'));
        await tester.pumpAndSettle();

        // Verify repository was called
        expect(fakeProductRepo.addCount, 1);
        expect(fakeProductRepo.lastAddedProduct, isNotNull);
        expect(fakeProductRepo.lastAddedProduct!.name, 'Test Laptop');
        expect(fakeProductRepo.lastAddedProduct!.brand, 'Dell');
        expect(fakeProductRepo.lastAddedProduct!.category, 'Laptop');
        expect(fakeProductRepo.lastAddedProduct!.price, 1299.99);
        expect(fakeProductRepo.lastAddedProduct!.stock, 10);
        expect(fakeProductRepo.lastAddedProduct!.specs.cpu, 'Intel Core i7');
        expect(fakeProductRepo.lastAddedProduct!.specs.ram, '16GB');
        expect(fakeProductRepo.lastAddedProduct!.specs.storage, '512GB SSD');
        expect(fakeProductRepo.lastAddedProduct!.specs.gpu, 'RTX 4060');
        expect(fakeProductRepo.lastAddedProduct!.specs.battery, '90Wh');

        // Verify navigation to admin products page
        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products');
      });

      testWidgets('shows error snackbar and preserves values on save failure', (tester) async {
        fakeProductRepo.shouldFailAdd = true;
        await pumpProductFormPage(tester);

        // Fill all required fields with valid data
        await tester.enterText(find.byKey(const Key('product_form_name')), 'Test Laptop');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'Dell');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), '1299.99');
        await tester.enterText(find.byKey(const Key('product_form_stock')), '10');

        await tester.tap(find.text('Save Product'));
        await tester.pumpAndSettle();

        // Should show error snackbar
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.textContaining('Failed to add product'), findsWidgets);

        // Should stay on form page (not navigate)
        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products/new');

        // Values should be preserved
        final nameField = tester.widget<TextFormField>(find.byKey(const Key('product_form_name')));
        expect(nameField.controller?.text, 'Test Laptop');
      });

      testWidgets('navigates back to admin products on back button tap', (tester) async {
        await pumpProductFormPage(tester);

        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pumpAndSettle();

        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products');
      });
    });

    group('Edit mode (/admin/products/:productId/edit)', () {
      testWidgets('renders with "Edit Product" title', (tester) async {
        // Set up a product so edit mode works
        fakeProductRepo.products = [_makeProduct(id: 'test-123', name: 'Test Product')];
        await pumpProductFormPage(tester, productId: 'test-123');

        expect(find.text('Edit Product'), findsOneWidget);
        expect(find.text('Update Product'), findsOneWidget);
      });

      testWidgets('pre-fills form with product data from repository', (tester) async {
        // Set up product in repository
        fakeProductRepo.products = [
          _makeProduct(
            id: 'test-123',
            name: 'Original Laptop',
            brand: 'Dell',
            category: 'Laptop',
            price: 1299.99,
            stock: 10,
            imageUrl: 'https://example.com/image.jpg',
            specs: const ProductSpecs(
              cpu: 'Intel Core i7',
              ram: '16GB',
              storage: '512GB SSD',
              gpu: 'RTX 4060',
              battery: '90Wh',
            ),
          ),
        ];
        await pumpProductFormPage(tester, productId: 'test-123');

        // Wait for loading to complete
        await tester.pumpAndSettle();

        // Verify form is pre-filled
        final nameField = tester.widget<TextFormField>(find.byKey(const Key('product_form_name')));
        expect(nameField.controller?.text, 'Original Laptop');

        final brandField = tester.widget<TextFormField>(find.byKey(const Key('product_form_brand')));
        expect(brandField.controller?.text, 'Dell');

        final categoryField = tester.widget<TextFormField>(find.byKey(const Key('product_form_category')));
        expect(categoryField.controller?.text, 'Laptop');

        final priceField = tester.widget<TextFormField>(find.byKey(const Key('product_form_price')));
        expect(priceField.controller?.text, '1299.99');

        final stockField = tester.widget<TextFormField>(find.byKey(const Key('product_form_stock')));
        expect(stockField.controller?.text, '10');

        // Verify existing image URL is loaded (now handled by image picker preview)
        // The image picker shows the existing image in preview

        final cpuField = tester.widget<TextFormField>(find.byKey(const Key('product_form_cpu')));
        expect(cpuField.controller?.text, 'Intel Core i7');

        final ramField = tester.widget<TextFormField>(find.byKey(const Key('product_form_ram')));
        expect(ramField.controller?.text, '16GB');

        final storageField = tester.widget<TextFormField>(find.byKey(const Key('product_form_storage')));
        expect(storageField.controller?.text, '512GB SSD');

        final gpuField = tester.widget<TextFormField>(find.byKey(const Key('product_form_gpu')));
        expect(gpuField.controller?.text, 'RTX 4060');

        final batteryField = tester.widget<TextFormField>(find.byKey(const Key('product_form_battery')));
        expect(batteryField.controller?.text, '90Wh');
      });

      testWidgets('shows loading state while fetching product', (tester) async {
        // Set up products but don't wait for settle to catch loading state
        fakeProductRepo.products = [_makeProduct(id: 'test-123', name: 'Test')];
        setLargeViewport(tester);
        await tester.pumpWidget(
          buildTestApp(
            router: router,
            fakeAuthRepo: fakeAuthRepo,
            authController: authController,
            fakeProductRepo: fakeProductRepo,
          ),
        );
        await tester.pumpAndSettle();
        router.go('/admin/products/test-123/edit');
        await tester.pump(); // Just pump, don't wait for async load to complete

        // Should show loading indicator
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('shows error and navigates back when product not found', (tester) async {
        // Empty repository - product not found
        fakeProductRepo.products = [];
        // Don't use pumpProductFormPage as it waits for settle which navigates away
        setLargeViewport(tester);
        await tester.pumpWidget(
          buildTestApp(
            router: router,
            fakeAuthRepo: fakeAuthRepo,
            authController: authController,
            fakeProductRepo: fakeProductRepo,
          ),
        );
        await tester.pumpAndSettle();
        router.go('/admin/products/nonexistent/edit');
        await tester.pump(); // Process frame
        await tester.pump(const Duration(milliseconds: 10)); // Allow microtasks to complete

        // Should show error message
        expect(find.text('Product not found'), findsOneWidget);

        // Should navigate back to products list (post-frame callback)
        await tester.pumpAndSettle();

        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products');
      });

      testWidgets('calls repository.updateProduct on valid form submission', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'test-123', name: 'Original'),
        ];
        await pumpProductFormPage(tester, productId: 'test-123');
        await tester.pumpAndSettle();

        // Fill all required fields with valid data
        await tester.enterText(find.byKey(const Key('product_form_name')), 'Updated Laptop');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'HP');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), '1499.99');
        await tester.enterText(find.byKey(const Key('product_form_stock')), '5');

        await tester.tap(find.text('Update Product'));
        await tester.pumpAndSettle();

        // Verify repository was called
        expect(fakeProductRepo.updateCount, 1);
        expect(fakeProductRepo.lastUpdatedProduct, isNotNull);
        expect(fakeProductRepo.lastUpdatedProduct!.id, 'test-123');
        expect(fakeProductRepo.lastUpdatedProduct!.name, 'Updated Laptop');
        expect(fakeProductRepo.lastUpdatedProduct!.brand, 'HP');
        expect(fakeProductRepo.lastUpdatedProduct!.price, 1499.99);
        expect(fakeProductRepo.lastUpdatedProduct!.stock, 5);

        // Verify navigation to admin products page
        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products');
      });

      testWidgets('shows error snackbar and preserves values on update failure', (tester) async {
        fakeProductRepo.shouldFailUpdate = true;
        fakeProductRepo.products = [
          _makeProduct(id: 'test-123', name: 'Original'),
        ];
        await pumpProductFormPage(tester, productId: 'test-123');
        await tester.pumpAndSettle();

        // Fill all required fields with valid data
        await tester.enterText(find.byKey(const Key('product_form_name')), 'Updated Laptop');
        await tester.enterText(find.byKey(const Key('product_form_brand')), 'HP');
        await tester.enterText(find.byKey(const Key('product_form_category')), 'Laptop');
        await tester.enterText(find.byKey(const Key('product_form_price')), '1499.99');
        await tester.enterText(find.byKey(const Key('product_form_stock')), '5');

        await tester.tap(find.text('Update Product'));
        await tester.pumpAndSettle();

        // Should show error snackbar
        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.textContaining('Failed to update product'), findsWidgets);

        // Should stay on form page
        expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products/test-123/edit');

        // Values should be preserved
        final nameField = tester.widget<TextFormField>(find.byKey(const Key('product_form_name')));
        expect(nameField.controller?.text, 'Updated Laptop');
      });

      testWidgets('shows validation errors for empty required fields in edit mode', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'test-123', name: 'Original'),
        ];
        await pumpProductFormPage(tester, productId: 'test-123');
        await tester.pumpAndSettle();

        // Clear name and try to save
        await tester.enterText(find.byKey(const Key('product_form_name')), '');
        await tester.tap(find.text('Update Product'));
        await tester.pumpAndSettle();

        expect(find.text('Name is required'), findsOneWidget);
      });

      testWidgets('shows validation error for invalid price in edit mode', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'test-123', name: 'Original'),
        ];
        await pumpProductFormPage(tester, productId: 'test-123');
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('product_form_price')), 'invalid');
        await tester.tap(find.text('Update Product'));
        await tester.pumpAndSettle();

        expect(find.text('Price must be a positive number'), findsOneWidget);
      });

      testWidgets('shows validation error for negative stock in edit mode', (tester) async {
        fakeProductRepo.products = [
          _makeProduct(id: 'test-123', name: 'Original'),
        ];
        await pumpProductFormPage(tester, productId: 'test-123');
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('product_form_stock')), '-5');
        await tester.tap(find.text('Update Product'));
        await tester.pumpAndSettle();

        expect(find.text('Stock must be a non-negative integer'), findsOneWidget);
      });
    });

    group('Admin-only access', () {
      testWidgets('redirects customer to login with returnTo', (tester) async {
        // Create customer auth repo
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
        customerRouter.go('/admin/products/new');
        await tester.pumpAndSettle();

        // Should be redirected to login with returnTo
        final location = customerRouter.routerDelegate.currentConfiguration.uri.toString();
        expect(location, contains('/login?returnTo='));
        expect(location, contains('%2Fadmin%2Fproducts%2Fnew'));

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
        unauthRouter.go('/admin/products/new');
        await tester.pumpAndSettle();

        // Should be redirected to login with returnTo
        final location = unauthRouter.routerDelegate.currentConfiguration.uri.toString();
        expect(location, contains('/login?returnTo='));
        expect(location, contains('%2Fadmin%2Fproducts%2Fnew'));

        unauthAuthRepo.dispose();
        unauthAuthController.dispose();
      });
    });
  });
}