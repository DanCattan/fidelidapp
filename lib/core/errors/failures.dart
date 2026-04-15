// lib/core/errors/failures.dart
// ─────────────────────────────────────────────────────────────────────────────
// Domain-level error hierarchy using Dart sealed classes.
//
// WHY sealed classes over exceptions:
//  - Exhaustive switch forces callers to handle every failure type.
//  - No stack-trace noise in the UI — errors are *values*, not thrown objects.
//  - Pairs with fpdart's Either<Failure, T> for composable error chains.
//
// RULE: catch platform/Firebase exceptions in the DATA layer, map them to a
// Failure subclass, and surface via Left(failure) through the domain. The UI
// never catches exceptions — it only pattern-matches on Failure variants.
// ─────────────────────────────────────────────────────────────────────────────

/// Base class for all domain failures.
sealed class Failure {
  /// Creates a [Failure] with a human-readable [message].
  const Failure(this.message);

  /// A developer/user-facing description of the failure.
  final String message;

  @override
  String toString() => '$runtimeType(message: $message)';
}

/// The device has no network connectivity.
final class NetworkFailure extends Failure {
  /// Creates a [NetworkFailure].
  const NetworkFailure([super.message = 'Sin conexión a internet.']);
}

/// Firebase Auth returned an error (wrong password, email in use, etc.).
final class AuthFailure extends Failure {
  /// Creates an [AuthFailure].
  const AuthFailure(super.message);
}

/// The current user does not have permission to perform the requested action.
final class PermissionFailure extends Failure {
  /// Creates a [PermissionFailure].
  const PermissionFailure([
    super.message = 'No tienes permiso para realizar esta acción.',
  ]);
}

/// The commerce's subscription has expired. Triggers paywall redirect.
final class SubscriptionExpiredFailure extends Failure {
  /// Creates a [SubscriptionExpiredFailure].
  const SubscriptionExpiredFailure([
    super.message = 'Tu suscripción ha expirado. Por favor renuévala.',
  ]);
}

/// The commerce's subscription is in a pending/unverified state.
final class SubscriptionPendingFailure extends Failure {
  /// Creates a [SubscriptionPendingFailure].
  const SubscriptionPendingFailure([
    super.message = 'Tu suscripción está pendiente de verificación.',
  ]);
}

/// An unexpected error from Firebase or a Cloud Function.
final class ServerFailure extends Failure {
  /// Creates a [ServerFailure].
  const ServerFailure([super.message = 'Error en el servidor. Intenta de nuevo.']);
}

/// A Firestore / Cloud Firestore query error.
final class DatabaseFailure extends Failure {
  /// Creates a [DatabaseFailure].
  const DatabaseFailure([super.message = 'Error al acceder a la base de datos.']);
}

/// A local secure storage read/write error.
final class CacheFailure extends Failure {
  /// Creates a [CacheFailure].
  const CacheFailure([super.message = 'Error al acceder al almacenamiento local.']);
}

/// Input did not pass domain validation rules.
final class ValidationFailure extends Failure {
  /// Creates a [ValidationFailure] with the offending [field].
  const ValidationFailure({required this.field, required String message})
      : super(message);

  /// The name of the field that failed validation (e.g. `'email'`).
  final String field;
}

/// The requested loyalty program or resource was not found.
final class NotFoundFailure extends Failure {
  /// Creates a [NotFoundFailure].
  const NotFoundFailure([super.message = 'El recurso solicitado no fue encontrado.']);
}

/// The client does not have enough points to redeem the requested reward.
final class InsufficientPointsFailure extends Failure {
  /// Creates an [InsufficientPointsFailure].
  const InsufficientPointsFailure([
    super.message = 'No tienes suficientes puntos para canjear esta recompensa.',
  ]);
}

/// The reward is out of stock.
final class RewardOutOfStockFailure extends Failure {
  /// Creates a [RewardOutOfStockFailure].
  const RewardOutOfStockFailure([
    super.message = 'Esta recompensa está agotada.',
  ]);
}
