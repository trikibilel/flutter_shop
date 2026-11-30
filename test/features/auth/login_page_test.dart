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
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';

// Fake AuthRepository for testing
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({this.nextResult, this.currentUserValue, this.signInDelay, this.signInCompleter});

  AuthResult? nextResult;
  User? currentUserValue;
  Duration? signInDelay;
  Completer<AuthResult>? signInCompleter;

  @override
  Stream<User?> get authStateChanges => Stream.value(currentUserValue);

  @override
  User? get currentUser => currentUserValue;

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
    if (signInCompleter != null) {
      return signInCompleter!.future;
    }
    if (signInDelay != null) {
      await Future.delayed(signInDelay!);
    }
    return nextResult ??
        AuthFailure('Sign in failed. Please try again.');
  }

  @override
  Future<void> signOut() async {
    currentUserValue = null;
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    throw UnimplementedError('getCurrentUser not implemented in fake');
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
}) {
  return MaterialApp.router(
    theme: buildAppTheme(),
    routerConfig: router ??
        GoRouter(
          initialLocation: '/login',
          routes: [
            GoRoute(
              path: '/login',
              name: 'login',
              builder: (context, state) => const LoginPage(),
            ),
            GoRoute(
              path: '/register',
              name: 'register',
              builder: (context, state) => const Scaffold(body: Center(child: Text('Register'))),
            ),
            GoRoute(
              path: '/catalog',
              name: 'catalog',
              builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog'))),
            ),
          ],
        ),
    builder: (context, child) {
      return MultiProvider(
        providers: [
          Provider<AuthRepositoryInterface>.value(value: fakeRepo),
          ChangeNotifierProvider<AuthController>(
            create: (context) => AuthController(repository: fakeRepo),
          ),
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

    testWidgets('renders login form with email, password fields and submit button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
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
      fakeRepo.nextResult = AuthSuccess(_MockUser());

      final router = GoRouter(
        initialLocation: '/login',
        routes: [
          GoRoute(
            path: '/login',
            name: 'login',
            builder: (context, state) => const LoginPage(),
          ),
          GoRoute(
            path: '/register',
            name: 'register',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Register'))),
          ),
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog'))),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
          router: router,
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
      // Should navigate to /catalog
      expect(router.routerDelegate.currentConfiguration.uri.toString(), equals('/catalog'));
    });

    testWidgets('shows loading state during sign in', (WidgetTester tester) async {
      final completer = Completer<AuthResult>();
      fakeRepo.signInCompleter = completer;

      final router = GoRouter(
        initialLocation: '/login',
        routes: [
          GoRoute(
            path: '/login',
            name: 'login',
            builder: (context, state) => const LoginPage(),
          ),
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const Scaffold(body: Center(child: Text('Catalog'))),
          ),
        ],
      );

      await tester.pumpWidget(
        buildTestApp(
          child: const LoginPage(),
          fakeRepo: fakeRepo,
          router: router,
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
      fakeRepo.nextResult = AuthFailure('Invalid email or password');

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
      fakeRepo.nextResult = AuthSuccess(_MockUser());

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
      fakeRepo.nextResult = AuthFailure('Unable to sign in. Please try again.');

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
      fakeRepo.nextResult = AuthFailure('Too many attempts. Please try again later.');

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
      fakeRepo.nextResult = AuthFailure('Email/password auth is not enabled.');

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

      // Should navigate to /register
      expect(find.text('Register'), findsOneWidget);
    });
  });
}