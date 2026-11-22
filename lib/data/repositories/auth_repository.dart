/// Authentication repository for the Computer Shop app.
///
/// Wraps Firebase Auth and Cloud Firestore to provide a clean interface
/// for authentication operations and user document management.
library;

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth, User, UserCredential, FirebaseAuthException;
import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseFirestore, FieldValue, SetOptions, FirebaseException;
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

  /// Gets the current user's [AppUser] document (including role).
  Future<AppUser?> getCurrentUser();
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
  /// On success, attempts to create the admin bootstrap document.
  /// If bootstrap create succeeds, user gets 'admin' role; otherwise 'customer'.
  /// If user document write fails, the Auth user is deleted to avoid orphaned accounts.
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

      // Attempt admin bootstrap create before writing user document
      // First registration wins -> admin role; all others -> customer role
      // Any failure (already-exists, network, permission) fails closed to customer
      final bool isAdmin = await _attemptBootstrapCreate(user.uid);
      final String role = isAdmin ? 'admin' : 'customer';

      // Write user document with determined role
      // If this fails, delete the Auth user to avoid orphaned accounts
      try {
        await _writeUserDocument(user, role: role);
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
  @override
  Future<AppUser?> getCurrentUser() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        return await getUser(user.uid);
      }
      return null;
    } catch (_) {
      return null;
    }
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

  /// Attempts to create the admin bootstrap document.
  ///
  /// Returns true if the bootstrap was created (this user becomes admin),
  /// false if the bootstrap already exists or creation fails for any reason.
  /// Failures are swallowed — the fail-closed behavior defaults to customer role.
  Future<bool> _attemptBootstrapCreate(String uid) async {
    try {
      await _firestore.collection('config').doc('bootstrap').set({
        'adminUid': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException catch (e) {
      // Already exists (or any other error) -> fail closed to customer
      if (e.code == 'already-exists') {
        return false;
      }
      // Network error, permission denied, etc. -> fail closed to customer
      return false;
    } catch (_) {
      // Any other exception -> fail closed to customer
      return false;
    }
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