/// Authentication controller for the Computer Shop app.
///
/// Exposes authentication operations as a ChangeNotifier for UI consumption.
/// Listens to auth state changes and provides register, login, logout methods.
library;

import 'dart:async' show StreamSubscription;

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepository, AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;

/// Callback for error handling in UI.
typedef ErrorCallback = void Function(String message);

/// Controller for authentication state and operations.
class AuthController extends ChangeNotifier {
  /// Creates an [AuthController].
  AuthController({AuthRepositoryInterface? repository})
      : _repository = repository ?? AuthRepository() {
    // Read current user immediately for cold start session persistence
    _user = _repository.currentUser;
    _subscribeToAuthState();
  }

  final AuthRepositoryInterface _repository;
  late final StreamSubscription<User?> _authSubscription;

  /// Whether an auth operation is in progress.
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Current authenticated user, or null if not signed in.
  User? _user;
  User? get user => _user;

  /// Whether the user is currently signed in.
  bool get isSignedIn => _user != null;

  /// Stream of authentication state changes from the repository.
  Stream<User?> get authStateChanges => _repository.authStateChanges;

  /// Subscribes to auth state changes and updates internal state.
  void _subscribeToAuthState() {
    _authSubscription = _repository.authStateChanges.listen((User? user) {
      _user = user;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }

  /// Registers a new user with email and password.
  ///
  /// [onError] is called with a human-readable message if registration fails.
  /// On success, the auth state stream will emit the new user and navigation
  /// is handled by the router's redirect logic (story 1.5).
  Future<void> register({
    required String email,
    required String password,
    ErrorCallback? onError,
  }) async {
    _isLoading = true;
    notifyListeners();

    final AuthResult result = await _repository.register(
      email: email,
      password: password,
    );

    _isLoading = false;

    switch (result) {
      case AuthSuccess():
        // Success - auth state stream will update _user
        notifyListeners();
      case AuthFailure(:final message):
        onError?.call(message);
    }
  }

  /// Signs in an existing user with email and password.
  ///
  /// [onError] is called with a human-readable message if sign in fails.
  Future<void> signIn({
    required String email,
    required String password,
    ErrorCallback? onError,
  }) async {
    _isLoading = true;
    notifyListeners();

    final AuthResult result = await _repository.signIn(
      email: email,
      password: password,
    );

    _isLoading = false;

    switch (result) {
      case AuthSuccess():
        notifyListeners();
      case AuthFailure(:final message):
        onError?.call(message);
    }
  }

  /// Signs out the current user.
  Future<void> signOut() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _repository.signOut();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}