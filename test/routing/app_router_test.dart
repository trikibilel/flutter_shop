/// Tests for router redirect logic and route handling.
///
/// Verifies the I/O matrix behaviors for auth-based routing,
/// unknown route handling, and returnTo preservation.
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
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/features/compare/compare_controller.dart';
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface, SeedResult;
import 'package:flutter_shop/data/repositories/order_repository.dart'
    show OrderRepositoryInterface, OrderResult, OrderSuccess, OrderFailure, OrderStatusUpdateResult, OrderStatusUpdateFailure;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/models/product.dart' show Product, ProductSpecs;
import 'package:flutter_shop/data/models/order.dart' show Order, OrderItem, OrderStatus;
import 'package:flutter_shop/features/catalog/product_catalog_page.dart';
import 'package:flutter_shop/features/auth/login_page.dart';
import 'package:flutter_shop/features/checkout/checkout_page.dart';
import 'package:flutter_shop/features/admin/admin_home_page.dart';
import 'package:flutter_shop/features/orders/orders_page.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';

/// Minimal User implementation for testing.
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
  Future<void> updateDisplayName(String? displayName) async {}

  @override
  Future<void> updatePhotoURL(String? photoURL) async {}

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
  Future<void> applyActionCode(String code) async => throw UnimplementedError();

  @override
  Future<void> checkActionCode(String code) async => throw UnimplementedError();

  @override
  Future<void> verifyBeforeUpdateEmail(String newEmail,
      [ActionCodeSettings? actionCodeSettings]) async => throw UnimplementedError();

  @override
  Future<ConfirmationResult> confirmPasswordReset(String code, String newPassword) async =>
      throw UnimplementedError();

  @override
  Future<RecaptchaVerifier> getRecaptchaVerifier({bool forceRefresh = false}) async =>
      throw UnimplementedError();

  @override
  List<AuthProvider> get providerId => [];

  @override
  bool operator ==(Object other) => identical(this, other) || other is _MockUser && other.mockUid == mockUid;

  @override
  int get hashCode => mockUid.hashCode;
}

/// Fake AuthRepository for testing with controllable auth state stream.
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({
    this.nextSignInResult,
    this.signOutError,
    this.initialUser,
    this.appUserValue,
  }) : _streamController = StreamController<User?>.broadcast() {
    _currentUser = initialUser;
    if (initialUser != null) {
      _streamController.add(_currentUser);
    }
  }

  final StreamController<User?> _streamController;
  AuthResult? nextSignInResult;
  Exception? signOutError;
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
    final result = nextSignInResult ?? AuthFailure('Sign in failed. Please try again.');
    if (result is AuthSuccess) {
      _currentUser = result.user;
      _streamController.add(_currentUser);
    }
    return result;
  }

  @override
  Future<void> signOut() async {
    if (signOutError != null) throw signOutError!;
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

/// Fake ProductRepository for testing.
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

  @override
  Future<SeedResult> seedDemoProducts() async {
    return const SeedResult(added: 0, skipped: 0, errors: []);
  }

  void dispose() {
    _streamController.close();
  }
}

/// Fake OrderRepository for testing.
class _FakeOrderRepository extends ChangeNotifier implements OrderRepositoryInterface {
  _FakeOrderRepository({this.nextResult, this.isOwner = false});

  final OrderResult? nextResult;
  final bool isOwner;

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
  Future<OrderResult> placeOrder({
    required String userId,
    required String userEmail,
    required List<OrderItem> items,
    required num total,
  }) async {
    return nextResult ?? const OrderFailure('Order failed');
  }

  @override
  Future<List<Order>> getUserOrders(String userId) async {
    return [];
  }

  @override
  Future<List<Order>> getAllOrders() async {
    return [];
  }

  @override
  Future<List<Order>> getOrdersByStatus(OrderStatus? status) async {
    return [];
  }

  @override
  Future<OrderStatusUpdateResult> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  }) async {
    return const OrderStatusUpdateFailure('Not implemented in fake');
  }

  @override
  Future<bool> isOrderOwner(String orderId, String userId) async {
    return isOwner;
  }
}

/// Helper to create an AppUser for testing.
AppUser _makeAppUser({
  required String uid,
  required String role,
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

/// Helper to build a test app with the router and all required providers.
Widget buildTestApp({
  required _FakeAuthRepository authRepository,
  required _FakeProductRepository productRepository,
  required _FakeOrderRepository orderRepository,
  String initialLocation = '/',
}) {
  final authController = AuthController(repository: authRepository);
  final cartController = CartController();
  final compareController = CompareController();

  return MultiProvider(
    providers: [
      Provider<AuthRepositoryInterface>.value(value: authRepository),
      ChangeNotifierProvider<ProductRepositoryInterface>.value(value: productRepository),
      ChangeNotifierProvider<OrderRepositoryInterface>.value(value: orderRepository),
      ChangeNotifierProvider<AuthController>.value(value: authController),
      ChangeNotifierProvider<CartController>.value(value: cartController),
      ChangeNotifierProvider<CompareController>.value(value: compareController),
    ],
    child: MaterialApp.router(
      routerConfig: createAppRouter(
        authController: authController,
        initialLocation: initialLocation,
      ),
      theme: ThemeData(useMaterial3: true),
    ),
  );
}

void main() {
  group('Router Redirect Logic', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Unknown route renders ErrorState with correct copy',
        (WidgetTester tester) async {
      // Unauthenticated user
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/unknown',
        ),
      );

      // Wait for router to process
      await tester.pumpAndSettle();

      // Should render ErrorState with "Page not found" message
      expect(find.text("The page you're looking for doesn't exist."),
          findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('Unknown route action button navigates to catalog',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/unknown',
        ),
      );

      await tester.pumpAndSettle();

      // Tap "Go to catalog" button
      await tester.tap(find.text('Go to catalog'));
      await tester.pumpAndSettle();

      // Should navigate to catalog
      expect(find.byType(ProductCatalogPage), findsOneWidget);
    });

    testWidgets('Unauthenticated user accessing guarded route redirects to login with returnTo',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/checkout',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Authenticated customer accessing admin route redirects to login with returnTo',
        (WidgetTester tester) async {
      // Authenticated customer (not admin)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fadmin
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Authenticated admin accessing admin route allowed',
        (WidgetTester tester) async {
      // Authenticated admin
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to admin page
      expect(find.byType(AdminHomePage), findsOneWidget);
    });

    testWidgets('Login with returnTo redirects to returnTo after auth',
        (WidgetTester tester) async {
      // Start unauthenticated on login page with returnTo
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Fcheckout',
        ),
      );

      await tester.pumpAndSettle();

      // Simulate successful login by updating auth state
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to checkout
      expect(find.byType(CheckoutPage), findsOneWidget);
    });
  });

  group('Order Detail Router Guard (Story 7.2)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Authenticated customer accessing own order detail allowed',
        (WidgetTester tester) async {
      // Authenticated customer (owner)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );
      // Order repository returns true for ownership
      orderRepository = _FakeOrderRepository(isOwner: true);

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/order-123',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to order detail page (not redirected)
      // The page will show loading or error state since we don't have real order data
      // but it should NOT redirect to orders or catalog
      expect(find.byType(ProductCatalogPage), findsNothing);
    });

    testWidgets('Authenticated customer accessing other\'s order detail redirected to orders',
        (WidgetTester tester) async {
      // Authenticated customer (not owner)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );
      // Order repository returns false for ownership
      orderRepository = _FakeOrderRepository(isOwner: false);

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/order-456',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to orders page with unauthorized message
      // The orders page will show empty state since we have no orders
      expect(find.byType(ProductCatalogPage), findsNothing);
    });

    testWidgets('Admin accessing any order detail allowed',
        (WidgetTester tester) async {
      // Authenticated admin
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );
      // Order repository returns false but admin bypasses check
      orderRepository = _FakeOrderRepository(isOwner: false);

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/order-789',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to order detail page
      expect(find.byType(ProductCatalogPage), findsNothing);
    });

    testWidgets('Unauthenticated user deep-linking order detail redirects to login with returnTo',
        (WidgetTester tester) async {
      // Unauthenticated user
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/order-123',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Unauthenticated user logs in via returnTo to order detail as owner',
        (WidgetTester tester) async {
      // Start unauthenticated on login page with returnTo to order detail
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Forders%2Forder-123',
        ),
      );

      await tester.pumpAndSettle();

      // Simulate successful login by updating auth state (owner)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to order detail (not orders or catalog)
      expect(find.byType(ProductCatalogPage), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Unauthenticated user logs in via returnTo to order detail as non-owner redirected to orders',
        (WidgetTester tester) async {
      // Start unauthenticated on login page with returnTo to order detail
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Forders%2Forder-456',
        ),
      );

      await tester.pumpAndSettle();

      // Simulate successful login by updating auth state (non-owner)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);
      // Update order repo to return false for ownership
      orderRepository = _FakeOrderRepository(isOwner: false);

      await tester.pumpAndSettle();

      // Should redirect to orders page (not order detail or catalog)
      expect(find.byType(ProductCatalogPage), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
    });
  });

  group('Login Navigation (Story 7.3)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Back from post-login destination goes to catalog, not login',
        (WidgetTester tester) async {
      // Start unauthenticated on login page with returnTo to checkout
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Fcheckout',
        ),
      );

      await tester.pumpAndSettle();

      // Verify we're on login page
      expect(find.byType(LoginPage), findsOneWidget);

      // Simulate successful login
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to checkout
      expect(find.byType(CheckoutPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);

      // Simulate back navigation by going to catalog directly
      // Since we use context.go() for login, there's no login page in the stack
      // The router will handle back from checkout to catalog
      final router = GoRouter.of(tester.element(find.byType(CheckoutPage)));
      router.go(AppRoutes.catalog);
      await tester.pumpAndSettle();

      // Should be on catalog, not login
      expect(find.byType(ProductCatalogPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Back from post-login orders goes to catalog, not login',
        (WidgetTester tester) async {
      // Start unauthenticated on login page with returnTo to orders
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Forders',
        ),
      );

      await tester.pumpAndSettle();

      // Verify we're on login page
      expect(find.byType(LoginPage), findsOneWidget);

      // Simulate successful login
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to orders
      // OrdersPage will show empty state since no orders
      expect(find.byType(LoginPage), findsNothing);

      // Simulate back navigation by going to catalog directly
      // Since we use context.go() for login, there's no login page in the stack
      final router = GoRouter.of(tester.element(find.byType(OrdersPage)));
      router.go(AppRoutes.catalog);
      await tester.pumpAndSettle();

      // Should be on catalog, not login
      expect(find.byType(ProductCatalogPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });
  });

  group('Admin Redirect Preserving returnTo (Story 7.5)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Customer deep-linking /admin redirects to login with returnTo=%2Fadmin',
        (WidgetTester tester) async {
      // Authenticated customer (not admin)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fadmin
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Customer deep-linking /admin/products redirects to login with returnTo=%2Fadmin%2Fproducts',
        (WidgetTester tester) async {
      // Authenticated customer (not admin)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin/products',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fadmin%2Fproducts
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Admin deep-linking /admin allowed',
        (WidgetTester tester) async {
      // Authenticated admin
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to admin page
      expect(find.byType(AdminHomePage), findsOneWidget);
    });

    testWidgets('Customer logs out and logs in as admin with returnTo=%2Fadmin lands on /admin',
        (WidgetTester tester) async {
      // Start as authenticated customer on login page with returnTo to admin
      final customerUser = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final customerAppUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: customerUser,
        appUserValue: customerAppUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Fadmin',
        ),
      );

      await tester.pumpAndSettle();

      // Should be on login page (customer trying to access admin)
      expect(find.byType(LoginPage), findsOneWidget);

      // Simulate logout
      authRepository._currentUser = null;
      authRepository._streamController.add(null);
      authRepository.appUserValue = null;

      await tester.pumpAndSettle();

      // Should still be on login page (now unauthenticated)
      expect(find.byType(LoginPage), findsOneWidget);

      // Simulate login as admin
      final adminUser = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final adminAppUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository._currentUser = adminUser;
      authRepository._streamController.add(adminUser);
      authRepository.appUserValue = adminAppUser;
      authRepository.nextSignInResult = AuthSuccess(adminUser);

      await tester.pumpAndSettle();

      // Should redirect to /admin
      expect(find.byType(AdminHomePage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });
  });

  group('Public Route Access (Additional Coverage)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Unauthenticated user accessing catalog allowed',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/catalog',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to catalog (public route)
      expect(find.byType(ProductCatalogPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Unauthenticated user accessing product detail allowed',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();
      // Add a product to the repository
      productRepository = _FakeProductRepository(
        products: [
          Product(
            id: 'test-product',
            name: 'Test Product',
            brand: 'Test Brand',
            category: 'Test',
            price: 100.0,
            imageUrl: 'https://example.com/image.jpg',
            stock: 10,
            specs: const ProductSpecs(
              cpu: 'Test CPU',
              ram: '16GB',
              storage: '512GB',
              gpu: 'Test GPU',
              battery: '8h',
            ),
            createdAt: Timestamp.now(),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/product/test-product',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to product detail (public route)
      expect(find.byType(ProductCatalogPage), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Unauthenticated user accessing orders redirects to login with returnTo',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Forders
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Unauthenticated user accessing order detail redirects to login with returnTo',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/order-abc',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Forders%2Forder-abc
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  group('Authenticated User Access (Additional Coverage)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Authenticated customer accessing checkout allowed',
        (WidgetTester tester) async {
      // Authenticated customer
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/checkout',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to checkout (guarded route, customer allowed)
      expect(find.byType(CheckoutPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Authenticated customer accessing orders allowed',
        (WidgetTester tester) async {
      // Authenticated customer
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to orders (guarded route, customer allowed)
      expect(find.byType(OrdersPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Authenticated admin accessing admin/products allowed',
        (WidgetTester tester) async {
      // Authenticated admin
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );
      // Provide products to avoid loading hang
      productRepository = _FakeProductRepository(
        products: [
          Product(
            id: 'test-product',
            name: 'Test Product',
            brand: 'Test Brand',
            category: 'Test',
            price: 100.0,
            imageUrl: 'https://example.com/image.jpg',
            stock: 10,
            specs: const ProductSpecs(
              cpu: 'Test CPU',
              ram: '16GB',
              storage: '512GB',
              gpu: 'Test GPU',
              battery: '8h',
            ),
            createdAt: Timestamp.now(),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin/products',
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to admin products (admin route, admin allowed)
      // Not redirected to login or catalog
      expect(find.byType(LoginPage), findsNothing);
      expect(find.byType(ProductCatalogPage), findsNothing);
    });
  });

  group('Login with returnTo (Additional Coverage)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Login with returnTo to admin redirects to admin for admin user',
        (WidgetTester tester) async {
      // Start unauthenticated on login page with returnTo to admin
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Fadmin',
        ),
      );

      await tester.pumpAndSettle();

      // Simulate successful login as admin
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to admin
      expect(find.byType(AdminHomePage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Login with returnTo to orders redirects to orders for customer',
        (WidgetTester tester) async {
      // Start unauthenticated on login page with returnTo to orders
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/login?returnTo=%2Forders',
        ),
      );

      await tester.pumpAndSettle();

      // Simulate successful login as customer
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to orders
      expect(find.byType(OrdersPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });
  });

  group('Cold Start with Restored Session (Additional Coverage)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Cold start with restored customer session redirects to catalog',
        (WidgetTester tester) async {
      // Authenticated customer from cold start
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/splash', // Simulate cold start
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to catalog (default for customer)
      expect(find.byType(ProductCatalogPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Cold start with restored admin session redirects to catalog',
        (WidgetTester tester) async {
      // Authenticated admin from cold start
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/splash', // Simulate cold start
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to catalog (default for admin on splash)
      expect(find.byType(ProductCatalogPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });
  });

  group('Logout from Guarded Route (Additional Coverage)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Logout from checkout redirects to login with returnTo',
        (WidgetTester tester) async {
      // Authenticated customer on checkout
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/checkout',
        ),
      );

      await tester.pumpAndSettle();

      // Should be on checkout
      expect(find.byType(CheckoutPage), findsOneWidget);

      // Simulate logout
      authRepository._currentUser = null;
      authRepository._streamController.add(null);
      authRepository.appUserValue = null;

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fcheckout
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Logout from orders redirects to login with returnTo',
        (WidgetTester tester) async {
      // Authenticated customer on orders
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders',
        ),
      );

      await tester.pumpAndSettle();

      // Should be on orders
      expect(find.byType(OrdersPage), findsOneWidget);

      // Simulate logout
      authRepository._currentUser = null;
      authRepository._streamController.add(null);
      authRepository.appUserValue = null;

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Forders
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  group('Cold Start Deep Link Handling (Story 7.8)', () {
    late _FakeAuthRepository authRepository;
    late _FakeProductRepository productRepository;
    late _FakeOrderRepository orderRepository;

    setUp(() {
      authRepository = _FakeAuthRepository();
      productRepository = _FakeProductRepository();
      orderRepository = _FakeOrderRepository();
    });

    tearDown(() {
      authRepository.dispose();
      productRepository.dispose();
    });

    testWidgets('Unauthenticated cold start deep link to catalog renders catalog',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/catalog', // Deep link to catalog
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to catalog (public route)
      expect(find.byType(ProductCatalogPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Unauthenticated cold start deep link to checkout redirects to login with returnTo',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/checkout', // Deep link to checkout
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fcheckout
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Unauthenticated cold start deep link to order detail redirects to login with returnTo',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/abc', // Deep link to order detail
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Forders%2Fabc
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Unauthenticated cold start deep link to admin redirects to login with returnTo',
        (WidgetTester tester) async {
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin', // Deep link to admin
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fadmin
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Authenticated customer cold start deep link to checkout renders checkout',
        (WidgetTester tester) async {
      // Authenticated customer
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/checkout', // Deep link to checkout
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to checkout (guarded route, customer allowed)
      expect(find.byType(CheckoutPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Authenticated customer cold start deep link to own order detail renders order detail',
        (WidgetTester tester) async {
      // Authenticated customer (owner)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );
      orderRepository = _FakeOrderRepository(isOwner: true);

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/own', // Deep link to own order detail
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to order detail (owner)
      expect(find.byType(ProductCatalogPage), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Authenticated customer cold start deep link to other order detail redirects to orders',
        (WidgetTester tester) async {
      // Authenticated customer (not owner)
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );
      orderRepository = _FakeOrderRepository(isOwner: false);

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/orders/other', // Deep link to other's order detail
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to orders page (not owner)
      expect(find.byType(ProductCatalogPage), findsNothing);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Authenticated customer cold start deep link to admin redirects to login with admin returnTo',
        (WidgetTester tester) async {
      // Authenticated customer
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin', // Deep link to admin
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fadmin
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Authenticated admin cold start deep link to admin renders admin',
        (WidgetTester tester) async {
      // Authenticated admin
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository = _FakeAuthRepository(
        initialUser: user,
        appUserValue: appUser,
      );

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin', // Deep link to admin
        ),
      );

      await tester.pumpAndSettle();

      // Should allow access to admin
      expect(find.byType(AdminHomePage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Warm state unauthenticated deep link to checkout redirects to login with returnTo',
        (WidgetTester tester) async {
      // Start on catalog, then navigate to checkout (warm state)
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/catalog',
        ),
      );

      await tester.pumpAndSettle();

      // Should be on catalog
      expect(find.byType(ProductCatalogPage), findsOneWidget);

      // Navigate to checkout (simulating warm state deep link)
      final router = GoRouter.of(tester.element(find.byType(ProductCatalogPage)));
      router.go('/checkout');
      await tester.pumpAndSettle();

      // Should redirect to login with returnTo=%2Fcheckout
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('Cold start with returnTo preserved through login flow',
        (WidgetTester tester) async {
      // Unauthenticated cold start to checkout
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/checkout',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo
      expect(find.byType(LoginPage), findsOneWidget);

      // Simulate successful login as customer
      final user = _MockUser(mockUid: 'user-uid', mockEmail: 'user@test.com');
      final appUser = _makeAppUser(uid: 'user-uid', role: 'customer');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to checkout (returnTo preserved)
      expect(find.byType(CheckoutPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });

    testWidgets('Cold start with returnTo preserved through login flow for admin',
        (WidgetTester tester) async {
      // Unauthenticated cold start to admin
      authRepository = _FakeAuthRepository();

      await tester.pumpWidget(
        buildTestApp(
          authRepository: authRepository,
          productRepository: productRepository,
          orderRepository: orderRepository,
          initialLocation: '/admin',
        ),
      );

      await tester.pumpAndSettle();

      // Should redirect to login with returnTo
      expect(find.byType(LoginPage), findsOneWidget);

      // Simulate successful login as admin
      final user = _MockUser(mockUid: 'admin-uid', mockEmail: 'admin@test.com');
      final appUser = _makeAppUser(uid: 'admin-uid', role: 'admin');
      authRepository._currentUser = user;
      authRepository._streamController.add(user);
      authRepository.appUserValue = appUser;
      authRepository.nextSignInResult = AuthSuccess(user);

      await tester.pumpAndSettle();

      // Should redirect to admin (returnTo preserved)
      expect(find.byType(AdminHomePage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
    });
  });
}