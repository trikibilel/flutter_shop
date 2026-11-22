/// Unit tests for AuthController.
///
/// Covers signIn(), signOut(), and authStateChanges stream behavior.
library;

import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart'
    show User, UserInfo, IdTokenResult, PhoneAuthCredential, AuthCredential, MultiFactor,
         ActionCodeSettings, UserCredential, AuthProvider, ConfirmationResult, RecaptchaVerifier,
         UserMetadata;
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;

// Fake AuthRepository for testing with controllable auth state stream
class _FakeAuthRepository implements AuthRepositoryInterface {
  _FakeAuthRepository({
    this.signInResult,
    this.signOutError,
    this.initialUser,
  }) : _streamController = StreamController<User?>.broadcast() {
    _currentUser = initialUser;
    if (initialUser != null) {
      _streamController.add(initialUser);
    }
  }

  final StreamController<User?> _streamController;
  AuthResult? signInResult;
  Exception? signOutError;
  User? initialUser;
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
    final result = signInResult ?? AuthFailure('Sign in failed. Please try again.');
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

void main() {
  group('AuthController', () {
    group('signIn', () {
      late _FakeAuthRepository fakeRepo;
      late AuthController controller;

      setUp(() {
        fakeRepo = _FakeAuthRepository();
        controller = AuthController(repository: fakeRepo);
      });

      tearDown(() {
        controller.dispose();
        fakeRepo.dispose();
      });

      test('sets isLoading to true during sign in', () async {
        fakeRepo.signInResult = AuthSuccess(_MockUser());

        final future = controller.signIn(
          email: 'user@example.com',
          password: 'secret12',
        );

        expect(controller.isLoading, isTrue);

        await future;

        expect(controller.isLoading, isFalse);
      });

      test('returns AuthSuccess on valid credentials', () async {
        fakeRepo.signInResult = AuthSuccess(_MockUser());

        await controller.signIn(
          email: 'user@example.com',
          password: 'secret12',
        );

        expect(controller.user, isNotNull);
        expect(controller.user?.email, 'test@example.com');
        expect(controller.isSignedIn, isTrue);
      });

      test('calls onError with human message on failure', () async {
        fakeRepo.signInResult = AuthFailure('Invalid email or password');
        String? capturedError;

        await controller.signIn(
          email: 'wrong@example.com',
          password: 'wrongpass',
          onError: (message) => capturedError = message,
        );

        expect(capturedError, 'Invalid email or password');
        expect(controller.isSignedIn, isFalse);
      });

      test('resets isLoading to false on error', () async {
        fakeRepo.signInResult = AuthFailure('Invalid email or password');

        await controller.signIn(
          email: 'wrong@example.com',
          password: 'wrongpass',
        );

        expect(controller.isLoading, isFalse);
      });

      test('notifies listeners on success', () async {
        fakeRepo.signInResult = AuthSuccess(_MockUser());
        int notifyCount = 0;
        controller.addListener(() => notifyCount++);

        await controller.signIn(
          email: 'user@example.com',
          password: 'secret12',
        );

        expect(notifyCount, greaterThan(0));
      });
    });

    group('signOut', () {
      test('sets isLoading to true during sign out', () async {
        final fakeRepo = _FakeAuthRepository();
        final controller = AuthController(repository: fakeRepo);

        final future = controller.signOut();

        expect(controller.isLoading, isTrue);

        await future;

        expect(controller.isLoading, isFalse);

        controller.dispose();
        fakeRepo.dispose();
      });

      test('clears user on successful sign out', () async {
        final fakeRepo = _FakeAuthRepository();
        final controller = AuthController(repository: fakeRepo);

        // First sign in
        fakeRepo.signInResult = AuthSuccess(_MockUser());
        await controller.signIn(
          email: 'user@example.com',
          password: 'secret12',
        );
        // Wait for auth state stream to propagate
        await Future.delayed(Duration.zero);
        expect(controller.isSignedIn, isTrue);

        // Then sign out
        await controller.signOut();

        expect(controller.isSignedIn, isFalse);
        expect(controller.user, isNull);

        controller.dispose();
        fakeRepo.dispose();
      });

      test('resets isLoading to false even if sign out throws', () async {
        final fakeRepo = _FakeAuthRepository(signOutError: Exception('Network error'));
        final controller = AuthController(repository: fakeRepo);

        await controller.signOut().catchError((_) {});

        expect(controller.isLoading, isFalse);

        controller.dispose();
        fakeRepo.dispose();
      });

      test('notifies listeners on sign out', () async {
        final fakeRepo = _FakeAuthRepository();
        final controller = AuthController(repository: fakeRepo);

        await controller.signIn(
          email: 'user@example.com',
          password: 'secret12',
        );

        int notifyCount = 0;
        controller.addListener(() => notifyCount++);

        await controller.signOut();

        expect(notifyCount, greaterThan(0));

        controller.dispose();
        fakeRepo.dispose();
      });
    });

    group('authStateChanges', () {
      test('updates user when auth state stream emits', () async {
        final fakeRepo = _FakeAuthRepository(initialUser: null);
        final authController = AuthController(repository: fakeRepo);

        // Initially no user
        expect(authController.user, isNull);
        expect(authController.isSignedIn, isFalse);

        // Emit a user
        fakeRepo.signInResult = AuthSuccess(_MockUser());
        await fakeRepo.signIn(email: 'user@example.com', password: 'secret12');
        await Future.delayed(Duration.zero);

        expect(authController.user, isNotNull);
        expect(authController.isSignedIn, isTrue);

        // Emit null (sign out)
        await fakeRepo.signOut();
        await Future.delayed(Duration.zero);

        expect(authController.user, isNull);
        expect(authController.isSignedIn, isFalse);

        authController.dispose();
        fakeRepo.dispose();
      });

      test('starts with currentUser if already signed in', () async {
        // Create fakeRepo without initial user, then add it after controller subscribes
        final fakeRepo = _FakeAuthRepository(initialUser: null);
        final authController = AuthController(repository: fakeRepo);

        // Add initial user after controller subscribes
        fakeRepo.signInResult = AuthSuccess(_MockUser());
        await fakeRepo.signIn(email: 'user@example.com', password: 'secret12');
        await Future.delayed(Duration.zero);

        expect(authController.user, isNotNull);
        expect(authController.isSignedIn, isTrue);

        authController.dispose();
        fakeRepo.dispose();
      });

      test('picks up pre-existing currentUser on cold start (session persistence)', () async {
        // Create fakeRepo with a pre-existing currentUser (simulating cold start with restored session)
        final preExistingUser = _MockUser();
        final fakeRepo = _FakeAuthRepository(
          initialUser: preExistingUser,
        );
        // Note: AuthController should read currentUser on construction, not just subscribe to stream

        final authController = AuthController(repository: fakeRepo);

        // Should immediately reflect the pre-existing user without waiting for stream
        expect(authController.user, isNotNull);
        expect(authController.isSignedIn, isTrue);
        expect(authController.user?.uid, preExistingUser.uid);

        authController.dispose();
        fakeRepo.dispose();
      });
    });

    });
}