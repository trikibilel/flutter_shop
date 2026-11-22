/// Authentication repository for the Computer Shop app.
///
/// Wraps Firebase Auth and Cloud Firestore to provide a clean interface
/// for authentication operations and user document management.
library;

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth, User, UserCredential, FirebaseAuthException;
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore, FieldValue, SetOptions;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;

/// Result of an authentication operation.
sealed class AuthResult {
  const AuthResult();
}

/// Success with the created user.
class AuthSuccess extends AuthResult {
  /// Creates an [AuthSuccess].
  const AuthSuccess(this.user);

  /// The authenticated user.
  final User user;
}

/// Failure with a human-readable message.
class AuthFailure extends AuthResult {
  /// Creates an [AuthFailure].
  const AuthFailure(this.message);

  /// Human-readable error message.
  final String message;
}

/// Interface for authentication repository implementations.
///
/// Allows for testability and alternative implementations.
abstract interface class AuthRepositoryInterface {
  /// Stream of authentication state changes.
  Stream<User?> get authStateChanges;

  /// Current user, or null if not signed in.
  User? get currentUser;

  /// Registers a new user with email and password.
  Future<AuthResult> register({
    required String email,
    required String password,
  });

  /// Signs in an existing user with email and password.
  Future<AuthResult> signIn({
    required String email,
    required String password,
  });

  /// Signs out the current user.
  Future<void> signOut();
}

/// Repository for authentication operations.
class AuthRepository implements AuthRepositoryInterface {
  /// Creates an [AuthRepository].
  AuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _auth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Stream of authentication state changes.
  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Current user, or null if not signed in.
  @override
  User? get currentUser => _auth.currentUser;

  /// Registers a new user with email and password.
  ///
  /// On success, writes a user document to Firestore with role 'customer'.
  /// If Firestore write fails, the Auth user is deleted to avoid orphaned accounts.
  /// Story 1.4 will attempt to create the admin bootstrap and promote if successful.
  @override
  Future<AuthResult> register({
    required String email,
    required String password,
  }) async {
    UserCredential? credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        return AuthFailure('Registration succeeded but user is missing. Please try again.');
      }

      // Write user document with default 'customer' role
      // If this fails, delete the Auth user to avoid orphaned accounts
      try {
        await _writeUserDocument(user, role: 'customer');
      } on Exception {
        // Rollback: delete the Auth user since Firestore write failed
        try {
          await user.delete();
        } catch (_) {
          // If deletion also fails, log but don't obscure the original error
        }
        return AuthFailure('Account created but profile save failed. Please try again.');
      }

      return AuthSuccess(user);
    } on FirebaseAuthException catch (e) {
      return AuthFailure(_mapFirebaseAuthError(e));
    } catch (e) {
      return AuthFailure('Registration failed. Please try again.');
    }
  }

  /// Signs in an existing user with email and password.
  @override
  Future<AuthResult> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final User? user = credential.user;
      if (user == null) {
        return AuthFailure('Sign in succeeded but user is missing. Please try again.');
      }

      return AuthSuccess(user);
    } on FirebaseAuthException catch (e) {
      return AuthFailure(_mapFirebaseAuthError(e));
    } catch (e) {
      return AuthFailure('Sign in failed. Please try again.');
    }
  }

  /// Signs out the current user.
  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Fetches the [AppUser] document for the given UID.
  Future<AppUser?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      final data = doc.data();
      if (data != null) {
        return AppUser.fromFirestore(uid, data);
      }
    }
    return null;
  }

  /// Gets the current user's [AppUser] document.
  Future<AppUser?> getCurrentUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      return getUser(user.uid);
    }
    return null;
  }

  /// Writes a user document to Firestore.
  Future<void> _writeUserDocument(User user, {required String role}) async {
    final userRef = _firestore.collection('users').doc(user.uid);
    final userData = {
      'email': user.email ?? '',
      'name': user.displayName ?? user.email?.split('@').first ?? 'User',
      'role': role,
      'createdAt': FieldValue.serverTimestamp(),
    };
    await userRef.set(userData, SetOptions(merge: true));
  }

  /// Maps FirebaseAuthException codes to human-readable messages.
  String _mapFirebaseAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'email-already-in-use' => 'That email is already registered',
      'weak-password' => 'Password is too weak. Use at least 6 characters.',
      'invalid-email' => 'Enter a valid email address',
      'network-request-failed' => 'Unable to create account. Please try again.',
      'user-not-found' => 'Invalid email or password',
      'wrong-password' => 'Invalid email or password',
      'too-many-requests' => 'Too many attempts. Please try again later.',
      'operation-not-allowed' => 'Email/password auth is not enabled.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}