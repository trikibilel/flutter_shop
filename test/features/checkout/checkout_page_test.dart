/// Widget tests for CheckoutPage.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:firebase_auth/firebase_auth.dart'
    show User, UserCredential, IdTokenResult, AuthCredential, PhoneAuthCredential, MultiFactor, ActionCodeSettings, ConfirmationResult, AuthProvider, UserInfo, UserMetadata, RecaptchaVerifier;
import 'package:flutter_shop/features/checkout/checkout_page.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/core/services/notification_service.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/repositories/order_repository.dart'
    show OrderRepositoryInterface, OrderResult, OrderSuccess, OrderFailure, OrderStatusUpdateResult, OrderStatusUpdateFailure;
import 'package:flutter_shop/data/models/order.dart' show Order, OrderItem, OrderStatus;
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:go_router/go_router.dart';

class MockOrderRepository extends Mock implements OrderRepositoryInterface {}

class _FakeOrderRepository extends ChangeNotifier implements OrderRepositoryInterface {
  final OrderResult result;
  final void Function()? onPlaceOrder;
  _FakeOrderRepository(this.result, {this.onPlaceOrder});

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
    onPlaceOrder?.call();
    return result;
  }

  @override
  Future<List<Order>> getUserOrders(String userId) async => [];

  @override
  Future<List<Order>> getAllOrders() async => [];

  @override
  Future<List<Order>> getOrdersByStatus(OrderStatus? status) async => [];

  @override
  Future<OrderStatusUpdateResult> updateOrderStatus({
    required String orderId,
    required OrderStatus newStatus,
  }) async => const OrderStatusUpdateFailure('Not implemented in test');

  @override
  Future<bool> isOrderOwner(String orderId, String userId) async => false;
}

// Fake NotificationService for testing - doesn't request permissions
class _FakeNotificationService extends NotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> showOrderConfirmation({
    required num orderTotal,
    required String orderId,
  }) async => true;
}
class _TestCatalogPage extends StatelessWidget {
  const _TestCatalogPage();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: Text('Catalog')));
}

void main() {
  group('CheckoutPage', () {
    late CartController cartController;
    late AuthController authController;
    late _FakeOrderRepository mockOrderRepo;
    late GoRouter router;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      cartController = CartController();

      mockOrderRepo = _FakeOrderRepository(const OrderSuccess('order-123'));

      final fakeAuthRepo = _FakeAuthRepository(
        currentUserValue: _MockUser(mockUid: 'user-1', mockEmail: 'test@example.com'),
        currentAppUserValue: _makeAppUser(uid: 'user-1', role: 'customer'),
      );
      authController = AuthController(repository: fakeAuthRepo);

      router = GoRouter(
        initialLocation: AppRoutes.checkout,
        routes: [
          GoRoute(
            path: AppRoutes.catalog,
            name: 'catalog',
            builder: (context, state) => const _TestCatalogPage(),
          ),
          GoRoute(
            path: AppRoutes.cart,
            name: 'cart',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Cart'))),
          ),
          GoRoute(
            path: AppRoutes.checkout,
            name: 'checkout',
            builder: (context, state) => const CheckoutPage(),
          ),
          GoRoute(
            path: AppRoutes.login,
            name: 'login',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Login'))),
          ),
        ],
      );
    });

    tearDown(() {
      cartController.dispose();
      authController.dispose();
    });

    Widget buildTestWidget() {
      return MaterialApp.router(
        routerConfig: router,
        builder: (context, child) {
          return MultiProvider(
            providers: [
              ChangeNotifierProvider<CartController>.value(value: cartController),
              ChangeNotifierProvider<AuthController>.value(value: authController),
              ChangeNotifierProvider<OrderRepositoryInterface>.value(value: mockOrderRepo),
              Provider<NotificationService>.value(value: _FakeNotificationService()),
            ],
            child: child ?? const SizedBox(),
          );
        },
      );
    }

    testWidgets('empty cart shows empty state with Browse products button', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Your cart is empty'), findsOneWidget);
      expect(find.text('Add products from the catalog to proceed to checkout.'), findsOneWidget);
      expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);

      final browseButton = find.widgetWithText(AppButton, 'Browse products');
      expect(browseButton, findsOneWidget);

      await tester.tap(browseButton);
      await tester.pumpAndSettle();
      expect(find.byType(_TestCatalogPage), findsOneWidget);
    });

    testWidgets('cart with items shows order summary and place order button', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );
      cartController.increment('prod-1'); // qty = 2

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.text('Test Laptop'), findsOneWidget);
      expect(find.text('TestBrand'), findsOneWidget);
      expect(find.text('Qty: 2'), findsOneWidget);
      expect(find.text('Checkout'), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'Place order'), findsOneWidget);
    });

    testWidgets('place order succeeds and shows confirmation', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );

      bool placeOrderCalled = false;
      mockOrderRepo = _FakeOrderRepository(
        const OrderSuccess('order-123'),
        onPlaceOrder: () => placeOrderCalled = true,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final placeOrderButton = find.widgetWithText(AppButton, 'Place order');
      expect(placeOrderButton, findsOneWidget);

      await tester.tap(placeOrderButton);
      await tester.pump(); // First frame

      // Check if placeOrder was called
      expect(placeOrderCalled, isTrue);

      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Check confirmation
      expect(find.text('Order placed!'), findsOneWidget);
      expect(find.text('Order ID: order-123'), findsOneWidget);
    });

    testWidgets('place order failure shows error and preserves cart', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );

      mockOrderRepo = _FakeOrderRepository(const OrderFailure('Network error'));

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final placeOrderButton = find.widgetWithText(AppButton, 'Place order');
      await tester.tap(placeOrderButton);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Network error'), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'Place order'), findsOneWidget); // Still enabled
      // Cart should still have items
      expect(cartController.items.length, 1);
    });

    testWidgets('back button navigates to cart', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text('Cart'), findsOneWidget);
    });
  });
}

// Test helpers (copied from app_router_test.dart for mocking)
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
}

class _FakeAuthRepository extends Fake implements AuthRepositoryInterface {
  final User? currentUserValue;
  final AppUser? currentAppUserValue;
  _FakeAuthRepository({
    this.currentUserValue,
    this.currentAppUserValue,
  });
  @override
  Stream<User?> get authStateChanges => Stream.value(currentUserValue);
  @override
  User? get currentUser => currentUserValue;
  @override
  Future<AuthResult> register({required String email, required String password}) async => AuthFailure('Not implemented');
  @override
  Future<AuthResult> signIn({required String email, required String password}) async => AuthFailure('Not implemented');
  @override
  Future<void> signOut() async {}
  @override
  Future<AppUser?> getCurrentUser() async => currentAppUserValue;
}

AppUser _makeAppUser({required String uid, required String role}) {
  return AppUser(uid: uid, email: 'test@example.com', name: 'Test User', role: role, createdAt: Timestamp.now());
}