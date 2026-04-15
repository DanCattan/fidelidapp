// lib/domain/entities/app_user.dart
// ─────────────────────────────────────────────────────────────────────────────
// Core user entity. Agnostic to Firebase — maps from UserDTO in the data layer.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/user_role.dart';

/// Represents an authenticated application user.
///
/// This is a pure domain entity. No Firebase imports, no JSON methods.
/// The data layer is responsible for mapping [UserDTO] → [AppUser].
class AppUser {
  /// Creates an [AppUser].
  const AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.createdAt,
    this.photoUrl,
  });

  /// Firebase Auth UID — globally unique.
  final String id;

  /// Verified email address.
  final String email;

  /// User's display name.
  final String displayName;

  /// Whether this user is a [UserRole.commerce] or [UserRole.client].
  final UserRole role;

  /// Account creation timestamp (UTC).
  final DateTime createdAt;

  /// Optional profile photo URL.
  final String? photoUrl;

  /// Whether this user manages a commerce.
  bool get isCommerce => role == UserRole.commerce;

  /// Whether this user is a loyalty client.
  bool get isClient => role == UserRole.client;

  /// Returns true if this user's session is considered valid.
  bool get isAuthenticated => id.isNotEmpty && email.isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppUser &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          role == other.role;

  @override
  int get hashCode => id.hashCode ^ role.hashCode;

  @override
  String toString() => 'AppUser(id: $id, email: $email, role: $role)';
}
