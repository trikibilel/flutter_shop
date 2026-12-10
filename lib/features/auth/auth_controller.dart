/// Authentication controller for the Computer Shop app.
///
/// Exposes authentication operations as a ChangeNotifier for UI consumption.
/// Listens to auth state changes and provides register, login, logout methods.
/// Caches AppUser (including role) for synchronous access by router redirect.
library;

import 'dart:async' show StreamSubscription, Completer;

import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter_shop/data/repositories/auth_repository.dart'
    show AuthRepository, AuthRepositoryInterface, AuthResult, AuthSuccess, AuthFailure;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;
import 'package:flutter_shop/features/cart/cart_controller.dart' show CartController;
import 'package:flutter_shop/routing/navigation_analytics.dart' show NavigationAnalytics, UserRole;

/// Callback for error handling in UI.
typedef ErrorCallback = void Function(String message);

/// Controller for authentication state and operations.
class AuthController extends ChangeNotifier {
  /// Creates an [AuthController].
  AuthController({
    AuthRepositoryInterface? repository,
    NavigationAnalytics? navigationAnalytics,
    CartController? cartController,
  })  : _repository = repository ?? AuthRepository(),
        _analytics = navigationAnalytics ?? NavigationAnalytics.instance,
        _cartController = cartController,
        _initialized = Completer<void>.sync() {
    // Read current user immediately for cold start session persistence
    _user = _repository.currentUser;
    _subscribeToAuthState();
    // Fetch AppUser if already signed in (cold start with restored session)
    if (_user != null) {
      _fetchAndCacheAppUser().then((_) {
        if (!_initialized.isCompleted) _initialized.complete();
      });
    } else {
      _initialized.complete();
    }
  }

  /// A future that completes when the initial authentication state has been resolved.
  ///
  /// Tests can await this to ensure the auth controller is fully initialized
  /// before checking for role-dependent UI elements.
  final Completer<void> _initialized;
  Future<void> get initialized => _initialized.future;

  final AuthRepositoryInterface _repository;
  final NavigationAnalytics _analytics;
  final CartController? _cartController;
  late final StreamSubscription<User?> _authSubscription;
  bool _disposed = false;

  /// Whether an auth operation is in progress.
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// Current authenticated user, or null if not signed in.
  User? _user;
  User? get user => _user;

  /// Whether the user is currently signed in.
  bool get isSignedIn => _user != null;

  /// Cached AppUser with role information, or null if not signed in or not yet fetched.
  AppUser? _appUser;
  AppUser? get currentAppUser => _appUser;

  /// Completer for in-flight AppUser fetch to deduplicate concurrent requests.
  Completer<AppUser?>? _appUserFetchCompleter;

  /// Stream of authentication state changes from the repository.
  Stream<User?> get authStateChanges => _repository.authStateChanges;

  /// Subscribes to auth state changes and updates internal state.
  void _subscribeToAuthState() {
    var previousRole = UserRole.guest;
    User? previousUser;

    _authSubscription = _repository.authStateChanges.listen((User? user) async {
      if (_disposed) return;

      // Determine new role before state update
      UserRole newRole;
      if (user == null) {
        newRole = UserRole.guest;
      } else if (_appUser?.isAdmin == true) {
        newRole = UserRole.admin;
      } else {
        newRole = UserRole.customer;
      }

      // Only notify listeners if the auth state (signed in/out) actually changed
      // This prevents unnecessary router rebuilds on initial stream emission
      final bool authStateChanged = (previousUser == null) != (user == null);
      previousUser = user;

      _user = user;
      if (user != null) {
        // User signed in — fetch and cache AppUser for role resolution
        // Await the fetch so that _appUser is populated before notifying listeners
        await _fetchAndCacheAppUser();
        // Force a microtask boundary to ensure notifyListeners is processed by pumpAndSettle
        await Future.microtask(() {});
        // Check if disposed during await
        if (_disposed) return;
      } else {
        // User signed out — clear cached AppUser and any in-flight fetch
        _appUser = null;
        _appUserFetchCompleter?.complete(null);
        _appUserFetchCompleter = null;
      }

      // Re-check role after potential AppUser fetch
      if (user != null) {
        newRole = _appUser?.isAdmin == true ? UserRole.admin : UserRole.customer;
      }

      // Log auth state change if role changed
      if (newRole != previousRole) {
        _analytics.logAuthChange(fromRole: previousRole, toRole: newRole);
        previousRole = newRole;
      }

      // Only notify if auth state actually changed (signed in/out)
      // This avoids triggering GoRouter redirect re-evaluation on initial emission
      if (authStateChanged && !_disposed) {
        notifyListeners();
      }
    });
  }

  /// Fetches AppUser from repository and caches it for synchronous access.
  Future<void> _fetchAndCacheAppUser() async {
    // Deduplicate concurrent fetches
    if (_appUserFetchCompleter != null) return;
    if (_appUser != null) return;

    _appUserFetchCompleter = Completer<AppUser?>();

    try {
      final appUser = await _repository.getCurrentUser();
      if (_disposed) {
        _appUserFetchCompleter?.complete(null);
        _appUserFetchCompleter = null;
        return;
      }
      _appUser = appUser;
      _appUserFetchCompleter?.complete(appUser);
      _appUserFetchCompleter = null;
      // Don't notifyListeners here - the stream listener already notifies
      // when auth state changes. This avoids double redirect evaluation.
    } catch (_) {
      if (_disposed) {
        _appUserFetchCompleter?.complete(null);
        _appUserFetchCompleter = null;
        return;
      }
      // On fetch failure, fail closed — treat as customer (no admin access)
      _appUser = null;
      _appUserFetchCompleter?.complete(null);
      _appUserFetchCompleter = null;
      // Don't notifyListeners here - the stream listener already notifies
      // when auth state changes. This avoids double redirect evaluation.
    }
  }

  /// Gets the current user's AppUser (role) from the repository.
  ///
  /// Delegates to AuthRepository.getCurrentUser(). Returns cached value if available,
  /// otherwise fetches and caches it. Deduplicates concurrent fetch requests.
  Future<AppUser?> getCurrentUser() async {
    if (_disposed) return null;
    if (_appUser != null) return _appUser;
    if (_user == null) return null;

    // If a fetch is already in-flight, await its result
    if (_appUserFetchCompleter != null) {
      return _appUserFetchCompleter!.future;
    }

    _appUserFetchCompleter = Completer<AppUser?>();

    try {
      _appUser = await _repository.getCurrentUser();
      if (_disposed) {
        _appUserFetchCompleter?.complete(null);
        _appUserFetchCompleter = null;
        return null;
      }
      _appUserFetchCompleter?.complete(_appUser);
      _appUserFetchCompleter = null;
      notifyListeners();
      return _appUser;
    } catch (_) {
      if (_disposed) {
        _appUserFetchCompleter?.complete(null);
        _appUserFetchCompleter = null;
        return null;
      }
      _appUserFetchCompleter?.complete(null);
      _appUserFetchCompleter = null;
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _appUserFetchCompleter?.complete(null);
    _appUserFetchCompleter = null;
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
    if (_disposed) return;
    _isLoading = true;
    notifyListeners(); // UI needs to know about loading state

    final AuthResult result = await _repository.register(
      email: email,
      password: password,
    );

    if (_disposed) return;
    _isLoading = false;

    switch (result) {
      case AuthSuccess():
        // Success - auth state stream will update _user and trigger _fetchAndCacheAppUser
        // No notifyListeners() here; the stream listener handles it to avoid double navigation
        break;
      case AuthFailure(:final message):
        // Notify on failure so UI can show error and update loading state
        notifyListeners();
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
    if (_disposed) return;
    _isLoading = true;
    notifyListeners(); // UI needs to know about loading state

    final AuthResult result = await _repository.signIn(
      email: email,
      password: password,
    );

    if (_disposed) return;
    _isLoading = false;

    switch (result) {
      case AuthSuccess():
        // Success - auth state stream will update _user and trigger _fetchAndCacheAppUser
        // No notifyListeners() here; the stream listener handles it to avoid double navigation
        break;
      case AuthFailure(:final message):
        // Notify on failure so UI can show error and update loading state
        notifyListeners();
        onError?.call(message);
    }
  }

  /// Signs out the current user.
  ///
  /// Also clears the local cart (architecture D1, US-4.3).
  Future<void> signOut() async {
    if (_disposed) return;
    _isLoading = true;
    notifyListeners(); // UI needs to know about loading state

    try {
      // Clear cart before signing out so it's empty when auth state changes
      _cartController?.clear();
      await _repository.signOut();
    } finally {
      if (!_disposed) {
        _isLoading = false;
        // Stream listener will notify when auth state changes (user becomes null)
        // No need to notify here to avoid double notification
      }
    }
  }
}