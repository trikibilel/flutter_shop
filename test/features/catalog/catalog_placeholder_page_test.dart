/// Widget tests for the CatalogPlaceholderPage.
///
/// Covers signed-in/signed-out app bar states and logout interaction.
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
import 'package:flutter_shop/features/catalog/catalog_placeholder_page.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';

// Fake AuthRepository for testing
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({this.nextResult, this.currentUserValue, this.signInDelay, this.signInCompleter})
      : _streamController = StreamController<User?>.broadcast() {
    _currentUser = currentUserValue;
    _streamController.add(_currentUser);
  }

  final StreamController<User?> _streamController;
  AuthResult? nextResult;
  User? currentUserValue;
  Duration? signInDelay;
  Completer<AuthResult>? signInCompleter;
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
    if (signInCompleter != null) {
      return signInCompleter!.future;
    }
    if (signInDelay != null) {
      await Future.delayed(signInDelay!);
    }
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
    throw UnimplementedError('getCurrentUser not implemented in fake');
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
  GoRouter? router,
}) {
  return MaterialApp.router(
    theme: buildAppTheme(),
    routerConfig: router ??
        GoRouter(
          initialLocation: '/catalog',
          routes: [
            GoRoute(
              path: '/catalog',
              name: 'catalog',
              builder: (context, state) => const CatalogPlaceholderPage(),
            ),
            GoRoute(
              path: '/login',
              name: 'login',
              builder: (context, state) => const Scaffold(body: Center(child: Text('Login'))),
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
  group('CatalogPlaceholderPage', () {
    late _FakeAuthRepository fakeRepo;

    setUp(() {
      fakeRepo = _FakeAuthRepository();
    });

    testWidgets('shows login button when signed out', (WidgetTester tester) async {
      // Create repo with null initial user
      fakeRepo = _FakeAuthRepository(currentUserValue: null);

      await tester.pumpWidget(
        buildTestApp(
          child: const CatalogPlaceholderPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show login button in app bar
      expect(find.byIcon(Icons.login_outlined), findsOneWidget);
      expect(find.byIcon(Icons.logout_outlined), findsNothing);

      // Should show welcome message for guest
      expect(find.text('Welcome to Computer Shop'), findsOneWidget);
      expect(find.text('Go to Login'), findsOneWidget);
    });

    testWidgets('shows logout button when signed in', (WidgetTester tester) async {
      // Create repo with signed-in user
      fakeRepo = _FakeAuthRepository(currentUserValue: _MockUser());

      await tester.pumpWidget(
        buildTestApp(
          child: const CatalogPlaceholderPage(),
          fakeRepo: fakeRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Should show logout button in app bar
      expect(find.byIcon(Icons.logout_outlined), findsOneWidget);
      expect(find.byIcon(Icons.login_outlined), findsNothing);

      // Should show welcome message for signed-in user
      expect(find.text('Welcome back!'), findsOneWidget);
      expect(find.text('You are signed in. Browse our catalog of computers and accessories.'), findsOneWidget);
    });

    testWidgets('tapping logout button signs out and shows login button', (WidgetTester tester) async {
      // Create repo with signed-in user
      fakeRepo = _FakeAuthRepository(currentUserValue: _MockUser());

      await tester.pumpWidget(
        buildTestApp(
          child: const CatalogPlaceholderPage(),
          fakeRepo: fakeRepo,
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

      // Should show guest welcome message
      expect(find.text('Welcome to Computer Shop'), findsOneWidget);
    });

    testWidgets('tapping login button navigates to login page', (WidgetTester tester) async {
      // Create repo with null initial user
      fakeRepo = _FakeAuthRepository(currentUserValue: null);

      final router = GoRouter(
        initialLocation: '/catalog',
        routes: [
          GoRoute(
            path: '/catalog',
            name: 'catalog',
            builder: (context, state) => const CatalogPlaceholderPage(),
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
          child: const CatalogPlaceholderPage(),
          fakeRepo: fakeRepo,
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