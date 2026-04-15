// lib/domain/entities/user_role.dart
// ─────────────────────────────────────────────────────────────────────────────
// Defines the two user roles in FidelidApp.
// Stored as a string in Firestore to remain human-readable in the DB.
// ─────────────────────────────────────────────────────────────────────────────

/// Defines the two top-level roles in FidelidApp.
enum UserRole {
  /// Commerce owner — requires an active subscription, creates loyalty programs.
  commerce,

  /// Loyalty client — free access, accumulates and redeems points.
  client;

  /// Parses a Firestore string value back into a [UserRole].
  /// Case-insensitive to handle values entered via Firebase Console.
  static UserRole fromString(String value) {
    switch (value.trim().toLowerCase()) {
      case 'commerce':
        return UserRole.commerce;
      case 'client':
        return UserRole.client;
      default:
        return UserRole.client; // safe fallback
    }
  }

  /// Serializes to the Firestore string value.
  String get value => name;
}
