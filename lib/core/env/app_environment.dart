// lib/core/env/app_environment.dart
// ─────────────────────────────────────────────────────────────────────────────
// Defines the valid runtime environments. The environment is injected at
// startup and drives Firebase config, logging verbosity, and App Check provider.
// ─────────────────────────────────────────────────────────────────────────────

/// Enumerates the supported deployment environments.
///
/// Use [AppEnvironment.dev] with Firebase emulators locally.
/// Use [AppEnvironment.staging] to test against a staging Firebase project.
/// Use [AppEnvironment.prod] for the live production Firebase project.
enum AppEnvironment {
  /// Local development — uses Firebase emulators, verbose logging, debug App Check.
  dev,

  /// Staging — real Firebase project, debug App Check, sampling analytics.
  staging,

  /// Production — enforced App Check, no emulators, minimal logging.
  prod;

  /// Returns whether this is a non-production environment.
  bool get isDebug => this != AppEnvironment.prod;

  @override
  String toString() => name.toUpperCase();
}
