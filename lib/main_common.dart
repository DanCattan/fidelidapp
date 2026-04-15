// lib/main_common.dart
// ─────────────────────────────────────────────────────────────────────────────
// This is the shared app bootstrap. All flavors call [mainCommon] with their
// respective [AppEnvironment]. This ensures a single initialization path,
// preventing environment-specific bugs slipping into production.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/app.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:fidelidapp/core/env/env_config.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/core/services/geofence_service.dart';
import 'package:fidelidapp/core/services/notification_service.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Shared entry point called by all flavor mains.
///
/// Responsibilities:
///  1. Initialize Flutter bindings
///  2. Configure Firebase for the given environment
///  3. Activate Firebase App Check (attestation = server-side trust)
///  4. Configure Dependency Injection graph
///  5. Lock screen orientation (portrait-primary enforced)
///  6. Run the app inside a [ProviderScope]
Future<void> mainCommon(AppEnvironment environment) async {
  // Ensure Flutter engine is initialized before any platform channel call.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize date formatting for Spanish locale
  await initializeDateFormatting('es', null);

  // Configure the global environment so all layers can read it via DI.
  EnvConfig.initialize(environment);

  AppLogger.init(environment);
  AppLogger.i('Bootstrap', 'Starting FidelidApp [$environment]');

  // Initialize Firebase with options matched to the current flavor.
  await Firebase.initializeApp(options: EnvConfig.current.firebaseOptions);

  // Connect to Local Emulators if configured for this environment
  if (EnvConfig.current.useEmulators) {
    // Get host from config, default to localhost for desktop/web or 10.0.2.2 for Android emulator
    final host =
        EnvConfig.current.firestoreEmulatorHost?.split(':').first ??
        (defaultTargetPlatform == TargetPlatform.android
            ? '10.0.2.2'
            : '127.0.0.1');

    try {
      // IMPORTANT: Local persistence can cause "unavailable" errors when connecting to emulators 
      // if it's already attempting to sync with a real project or cached data is corrupt.
      // We explicitly disable it here to ensure clean emulator connection for DEV.
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: false,
      );

      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
      await FirebaseStorage.instance.useStorageEmulator(host, 9199);
      
      AppLogger.i(
        'Bootstrap',
        'Connected to Firebase Local Emulators on $host (Firestore:8080, Auth:9099, Functions:5001, Storage:9199). Local persistence DISABLED for dev stability.',
      );
    } on Exception catch (e) {
      AppLogger.e('Bootstrap', 'Failed to connect to emulators: $e');
    }
  }

  // ─── App Check ────────────────────────────────────────────────────────────
  // App Check prevents unauthorized clients from accessing Firebase resources.
  // We activate it for all environments. In non-prod environments (DEV/STAGING), 
  // we use the 'debug' provider to allow testing on emulators and physical devices 
  // with a debug token. In PROD, we use Play Integrity/App Attest for maximum security.
  await FirebaseAppCheck.instance.activate(
    androidProvider: environment == AppEnvironment.prod
        ? AndroidProvider.playIntegrity
        : AndroidProvider.debug,
    appleProvider: environment == AppEnvironment.prod
        ? AppleProvider.deviceCheck
        : AppleProvider.debug,
    webProvider: ReCaptchaV3Provider(
      EnvConfig.current.recaptchaSiteKey,
    ),
  );

  // ─── Dependency Injection ─────────────────────────────────────────────────
  // All services, repositories and use cases are registered here.
  // The rest of the app only ever asks GetIt for what it needs.
  await configureDependencies(environment);

  // Initialize Notifications & Geofencing
  try {
    final notificationService = getIt<NotificationService>();
    await notificationService.initialize();
    
    final geofenceService = getIt<GeofenceService>();
    await geofenceService.startMonitoring();
  } catch (e) {
    AppLogger.e('Bootstrap', 'Failed to initialize Notification/Geofence services: $e');
  }

  // Enforce portrait mode for consistent UX on small phones.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    // ProviderScope is the root of Riverpod's state container.
    // All providers are scoped here — no global state outside this tree.
    const ProviderScope(child: FidelidApp()),
  );
}
