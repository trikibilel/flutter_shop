/// Widget tests for the LoginPage.
///
/// Covers all I/O matrix scenarios from the spec:
/// - Valid login
/// - Invalid email format
/// - Empty password
/// - Wrong credentials
/// - Network failure
/// - Too many requests
/// - Operation not allowed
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
import 'package:flutter_shop/features/auth/login_page.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface, SeedResult;
import 'package:flutter_shop/data/models/product.dart' show Product;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/routing/app_router.dart' show createAppRouter, AppRoutes;

// Fake AuthRepository for testing with controllable auth state stream.
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({
    this.nextSignInResult,
    this.signOutError,
    this.initialUser,
    this.appUserValue,
    this.signInCompleter,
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
  Completer<AuthResult>? signInCompleter;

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
    AuthResult result;
    if (signInCompleter != null) {
      result = await signInCompleter!.future;
    } else {
      result = nextSignInResult ?? AuthFailure('Sign in failed. Please try again.');
    }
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
    throw UnimplementedError('deleteProduct not needed for this test');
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
  bool operator ==(Object other) => identical(this, other) || other is _MockUser && other.mockUid == mockUid;

  @override
  int get hashCode => mockUid.hashCode;
}

// Helper to build the app with test providers
Widget buildTestApp({
  required Widget child,
  required _FakeAuthRepository fakeRepo,
  _MockUser? testUser,
  GoRouter? router,
  _FakeProductRepository? fakeProductRepo,
  AuthController? authController,
}) {
  final productRepo = fakeProductRepo ?? _FakeProductRepository();
  final authCtrl = authController ?? AuthController(repository: fakeRepo);
  final routerConfig = router ?? createAppRouter(authController: authCtrl, initialLocation: AppRoutes.login);

  return MaterialApp.router(
    theme: buildAppTheme(),
    routerConfig: routerConfig,
    builder: (context, child) {
      return MultiProvider(
        providers: [
          Provider<AuthRepositoryInterface>.value(value: fakeRepo),
          ChangeNotifierProvider<ProductRepositoryInterface>.value(value: productRepo),
          ChangeNotifierProvider<AuthController>.value(value: authCtrl),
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
  group('LoginPage', () {
    late _FakeAuthRepository fakeRepo;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
    });

    tearDown(() {
      fakeRepo.dispose();
    });

    testWidgets('renders login form with email, password fields and submit button',
        (WidgetTester tester) async {
      // Use real router with initialLocation /login to avoid splash redirect
      final authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController, initialLocation: AppRoutes.login);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
          router: router,
          authController: authController,
        ),
      );
      await tester.pumpAndSettle();

      // App bar title
      expect(find.text('Sign In'), findsWidgets); // App bar title + button label
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.widgetWithText(AppButton, 'Sign In'), findsOneWidget);
      expect(find.text("Don't have an account? "), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'Sign Up'), findsOneWidget);
      expect(find.text('Forgot password?'), findsOneWidget);
    });

    testWidgets('navigates to catalog on successful login', (WidgetTester tester) async {
      fakeRepo.nextSignInResult = AuthSuccess(_MockUser());

      // Use real router with redirect logic - share AuthController between router and provider
      // Set initialLocation to /login to avoid splash redirect
      final authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController, initialLocation: AppRoutes.login);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
          router: router,
          authController: authController,
        ),
      );
      await tester.pumpAndSettle();

      // Enter valid credentials
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret12',
      );

      // Tap submit
      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      // Should not show error
      expect(find.text('Invalid email or password'), findsNothing);
      // Should navigate to /catalog via redirect hook
      expect(router.routerDelegate.currentConfiguration.uri.toString(), equals('/catalog'));
    });

    testWidgets('shows loading state during sign in', (WidgetTester tester) async {
      final completer = Completer<AuthResult>();
      fakeRepo.signInCompleter = completer;

      // Use real router with redirect logic - share AuthController between router and provider
      final authController = AuthController(repository: fakeRepo);
      final router = createAppRouter(authController: authController, initialLocation: AppRoutes.login);

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
          router: router,
          authController: authController,
        ),
      );
      await tester.pumpAndSettle();

      // Enter valid credentials
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret12',
      );

      // Tap submit and pump to trigger loading state
      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pump();

      // Should show loading spinner on button (isLoading = true)
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Complete the sign in
      completer.complete(AuthSuccess(_MockUser()));

      await tester.pumpAndSettle();

      // Should navigate to catalog
      expect(router.routerDelegate.currentConfiguration.uri.toString(), equals('/catalog'));
    });

    testWidgets('shows inline error for invalid email format', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Enter invalid email
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'not-an-email',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret12',
      );

      // Tap submit
      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      // Should show inline error under email field
      expect(find.text('Enter a valid email address'), findsOneWidget);
    });

    testWidgets('shows inline error for empty password', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Enter valid email but empty password
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        '',
      );

      // Tap submit
      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      // Should show inline error under password field
      expect(find.text('Enter a password'), findsOneWidget);
    });

    testWidgets('shows form-level error for wrong credentials', (WidgetTester tester) async {
      fakeRepo.nextSignInResult = AuthFailure('Invalid email or password');

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Enter valid credentials
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'wrong@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'wrongpass',
      );

      // Tap submit
      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      // Should show form-level error
      expect(find.text('Invalid email or password'), findsOneWidget);
    });

    // testWidgets('shows loading state during sign in', (WidgetTester tester) async {
//   // TODO: Fix loading state test - Consumer not rebuilding in test environment
//   // This is tested in AuthController unit tests
// });

    testWidgets('navigates to catalog on successful login', (WidgetTester tester) async {
      fakeRepo.nextSignInResult = AuthSuccess(_MockUser());

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Enter valid credentials
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret12',
      );

      // Tap submit
      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      // Should not show error
      expect(find.text('Invalid email or password'), findsNothing);
    });

    testWidgets('shows retryable error for network failure', (WidgetTester tester) async {
      fakeRepo.nextSignInResult = AuthFailure('Unable to sign in. Please try again.');

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Enter valid credentials
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret12',
      );

      // Tap submit
      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      // Should show ErrorState with retry
      expect(find.text('Unable to sign in. Please try again.'), findsOneWidget);
      expect(find.byType(ErrorState), findsOneWidget);
    });

    testWidgets('shows too many requests error', (WidgetTester tester) async {
      fakeRepo.nextSignInResult = AuthFailure('Too many attempts. Please try again later.');

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret12',
      );

      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Too many attempts. Please try again later.'), findsOneWidget);
    });

    testWidgets('shows operation not allowed error', (WidgetTester tester) async {
      fakeRepo.nextSignInResult = AuthFailure('Email/password auth is not enabled.');

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'user@example.com',
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'secret12',
      );

      await tester.tap(find.widgetWithText(AppButton, 'Sign In'));
      await tester.pumpAndSettle();

      expect(find.text('Email/password auth is not enabled.'), findsOneWidget);
    });

    testWidgets('Sign Up button navigates to register page', (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(AppButton, 'Sign Up'));
      await tester.pumpAndSettle();

      // Should navigate to /register and show RegisterPage with "Create Account" title
      // AppBar title + body headline = multiple matches
      expect(find.text('Create Account'), findsWidgets);
    });
  });
}