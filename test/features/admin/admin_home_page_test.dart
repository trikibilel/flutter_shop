/// Widget tests for [AdminHomePage];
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
import 'package:flutter_shop/features/admin/admin_home_page.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface;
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
    };
  }

  final StreamController<List<Product>> _streamController;
  List<Product>? products;
  String? errorMessage;
  bool loading;
  int fetchCount = 0;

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
  group('AdminHomePage', () {
    late _FakeAuthRepository fakeAuthRepo;
    late _FakeProductRepository fakeProductRepo;
    late AuthController authController;
    late GoRouter router;

    setUp(() {
      fakeAuthRepo = _FakeAuthRepository(
        initialUser: _MockUser(),
        appUserValue: _makeAppUser(uid: 'test-uid', role: 'admin'),
      );
      fakeProductRepo = _FakeProductRepository(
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
      );
      authController = AuthController(repository: fakeAuthRepo);
      router = createAppRouter(authController: authController);
    });

    tearDown(() {
      fakeAuthRepo.dispose();
      fakeProductRepo.dispose();
      authController.dispose();
    });

    Future<void> pumpAdminHome(WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          router: router,
          fakeAuthRepo: fakeAuthRepo,
          authController: authController,
          fakeProductRepo: fakeProductRepo,
        ),
      );
      // Navigate to admin route
      await tester.pumpAndSettle();
      router.go('/admin');
      await tester.pumpAndSettle();
    }

    testWidgets('renders three action buttons', (tester) async {
      await pumpAdminHome(tester);

      // Verify three action buttons are present
      expect(find.text('Products'), findsOneWidget);
      expect(find.text('Orders'), findsOneWidget);
      expect(find.text('Seed Demo Data'), findsOneWidget);

      // Verify icons are present
      expect(find.byIcon(Icons.inventory_2_outlined), findsOneWidget);
      expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome_outlined), findsOneWidget);
    });

    testWidgets('navigates to Products page when Products button tapped', (tester) async {
      await pumpAdminHome(tester);

      await tester.tap(find.text('Products'));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/products');
    });

    testWidgets('navigates to Orders page when Orders button tapped', (tester) async {
      await pumpAdminHome(tester);

      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/orders');
    });

    testWidgets('navigates to Seed page when Seed Demo Data button tapped', (tester) async {
      await pumpAdminHome(tester);

      await tester.tap(find.text('Seed Demo Data'));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/admin/seed');
    });

    testWidgets('shows back button in AppBar that navigates to catalog', (tester) async {
      await pumpAdminHome(tester);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, '/catalog');
    });

    testWidgets('renders placeholder notice about future stories', (tester) async {
      await pumpAdminHome(tester);

      expect(
        find.textContaining('Product CRUD, Order Queue, and Seed Demo Data'),
        findsOneWidget,
      );
      expect(
        find.textContaining('US-5.2 through US-5.6'),
        findsOneWidget,
      );
    });

    testWidgets('uses primary style for Products and Orders, secondary for Seed', (tester) async {
      await pumpAdminHome(tester);

      // Find AppButtons and verify styles
      final appButtons = tester.widgetList<AppButton>(find.byType(AppButton)).toList();
      expect(appButtons.length, 3);

      // Products and Orders should be primary
      expect(appButtons[0].style, AppButtonStyle.primary);
      expect(appButtons[1].style, AppButtonStyle.primary);

      // Seed should be secondary
      expect(appButtons[2].style, AppButtonStyle.secondary);
    });
  });
}