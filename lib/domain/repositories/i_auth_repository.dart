// lib/domain/repositories/i_auth_repository.dart
// ─────────────────────────────────────────────────────────────────────────────
// Contract that defines what the Auth domain needs from the data layer.
// The data layer implements this. The domain depends on this interface,
// never on the implementation (Dependency Inversion Principle).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fpdart/fpdart.dart';

/// Contract for authentication operations.
abstract interface class IAuthRepository {
  /// Returns the currently authenticated user, or null if unauthenticated.
  ///
  /// Emits a new value whenever auth state changes (login, logout, token refresh).
  Stream<AppUser?> get authStateChanges;

  /// Returns the currently authenticated user, or [AuthFailure] if none.
  TaskEither<Failure, AppUser> getCurrentUser();

  /// Signs in with [email] and [password].
  ///
  /// Returns [AuthFailure] on invalid credentials or network issues.
  TaskEither<Failure, AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  /// Creates a new account with [email], [password], [displayName] and [role].
  ///
  /// Also creates the Firestore user document and the role-specific profile
  /// (commerce or client) in a single batch write.
  TaskEither<Failure, AppUser> signUp({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
  });

  /// Signs in with Google account.
  TaskEither<Failure, AppUser> signInWithGoogle();

  /// Signs in with Apple account.
  TaskEither<Failure, AppUser> signInWithApple();

  /// Signs out the current user.
  TaskEither<Failure, Unit> signOut();

  /// Sends a password reset email to [email].
  TaskEither<Failure, Unit> sendPasswordResetEmail(String email);
}
