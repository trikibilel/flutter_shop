/// User model for the Computer Shop app.
///
/// Matches the Firestore `users/{uid}` document schema:
/// - uid: string (document ID)
/// - email: string
/// - name: string
/// - role: 'admin' | 'customer'
/// - createdAt: Timestamp
library;

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

/// Represents a user in the app.
class AppUser {
  /// Creates an [AppUser].
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    required this.createdAt,
  });

  /// The user's unique identifier (Firebase Auth UID).
  final String uid;

  /// The user's email address.
  final String email;

  /// The user's display name.
  final String name;

  /// The user's role: 'admin' or 'customer'.
  final String role;

  /// When the user account was created.
  final Timestamp createdAt;

  /// Whether the user has admin privileges.
  bool get isAdmin => role == 'admin';

  /// Creates an [AppUser] from a Firestore document snapshot.
  factory AppUser.fromFirestore(
    String uid,
    Map<String, dynamic> data,
  ) {
    return AppUser(
      uid: uid,
      email: data['email'] as String? ?? '',
      name: data['name'] as String? ?? '',
      role: data['role'] as String? ?? 'customer',
      createdAt: data['createdAt'] as Timestamp? ?? Timestamp.now(),
    );
  }

  /// Converts this [AppUser] to a map for Firestore.
  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'name': name,
      'role': role,
      'createdAt': createdAt,
    };
  }

  /// Creates a copy of this [AppUser] with the given fields replaced.
  AppUser copyWith({
    String? uid,
    String? email,
    String? name,
    String? role,
    Timestamp? createdAt,
  }) {
    return AppUser(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'AppUser(uid: $uid, email: $email, name: $name, role: $role)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppUser &&
        other.uid == uid &&
        other.email == email &&
        other.name == name &&
        other.role == role &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(uid, email, name, role, createdAt);
  }
}