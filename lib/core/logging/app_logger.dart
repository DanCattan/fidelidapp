// lib/core/logging/app_logger.dart
// ─────────────────────────────────────────────────────────────────────────────
// Centralized logging facade wrapping the `logger` package.
// In PROD, only WARNING and above are emitted. In DEV/STAGING, all levels fire.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:logger/logger.dart';

/// Global logger. Initialize once via [AppLogger.init].
class AppLogger {
  AppLogger._();

  static late Logger _logger;
  static bool _initialized = false;

  /// Initializes the logger. Must be called before any log statements.
  static void init(AppEnvironment env) {
    _logger = Logger(
      // Suppress verbose/debug in production.
      level: env == AppEnvironment.prod ? Level.warning : Level.trace,
      printer: PrettyPrinter(
        methodCount: 2,
        errorMethodCount: 8,
        lineLength: 120,
        colors: true,
        printEmojis: true,
        dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
      ),
    );
    _initialized = true;
  }

  /// Log a trace-level message. Use for very detailed data flow tracing.
  static void t(String tag, String message) {
    if (!_initialized) return;
    _logger.t('[$tag] $message');
  }

  /// Log an info-level message. General milestones.
  static void i(String tag, String message) {
    if (!_initialized) return;
    _logger.i('[$tag] $message');
  }

  /// Log a warning. Non-fatal but unexpected.
  static void w(String tag, String message, [Object? error]) {
    if (!_initialized) return;
    _logger.w('[$tag] $message', error: error);
  }

  /// Log an error with optional stack trace.
  static void e(String tag, String message, [Object? error, StackTrace? st]) {
    if (!_initialized) return;
    _logger.e('[$tag] $message', error: error, stackTrace: st);
  }
}
