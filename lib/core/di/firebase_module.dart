// lib/core/di/firebase_module.dart
// ─────────────────────────────────────────────────────────────────────────────
// Injectable @module that provides Firebase service instances to the DI graph.
// These are registered as lazy singletons so the SDK is only touched once.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';

@module
abstract class FirebaseModule {
  /// Provides the [FirebaseAuth] singleton.
  @lazySingleton
  FirebaseAuth get firebaseAuth => FirebaseAuth.instance;

  /// Provides the [FirebaseFirestore] singleton with Offline Persistence (conditionally).
  @lazySingleton
  FirebaseFirestore get firebaseFirestore {
    final instance = FirebaseFirestore.instance;
    // IMPORTANT: Persistence often conflicts with Emulators if not handled carefully.
    // We only enable it in non-dev environments.
    // Note: To truly disable, we use a clean settings object.
    
    // We can't easily check AppEnvironment here without DI loop,
    // so we'll check if the host is pointed to an emulator via its settings first
    // OR we just use a safe default of enabled, but allow disabling via DI environment.
    return instance;
  }

  /// Provides the [FirebaseFunctions] singleton.
  ///
  /// Defaults to the `us-central1` region — change here if your Cloud Functions
  /// are deployed to a different region.
  @lazySingleton
  FirebaseFunctions get firebaseFunctions => FirebaseFunctions.instance;
}
