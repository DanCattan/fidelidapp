// lib/data/datasources/remote/firebase_auth_datasource.dart
// ─────────────────────────────────────────────────────────────────────────────
// Raw Firebase Auth operations. This is the ONLY place in the project that
// imports firebase_auth.
//
// WHY a separate datasource:
//  - Isolates the Firebase SDK behind a thin interface.
//  - Makes Firebase errors catchable and mappable in one place.
//  - The Repository implementation (above this layer) handles the mapping
//    from Firebase exceptions → domain Failures.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';

import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:injectable/injectable.dart';

/// Wraps Firebase Auth SDK calls.
///
/// All methods throw [FirebaseAuthException] on failure.
/// The repository layer catches these and maps them to [Failure] types.
@injectable
final class FirebaseAuthDataSource {
  /// Creates [FirebaseAuthDataSource].
  const FirebaseAuthDataSource(this._auth);

  final FirebaseAuth _auth;

  /// Returns the current Firebase [User], or null if unauthenticated.
  User? get currentUser => _auth.currentUser;

  /// Emits auth state changes.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Signs in with [email] and [password].
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    AppLogger.i('FirebaseAuthDataSource', 'Iniciando signInWithEmail...');
    return _auth
        .signInWithEmailAndPassword(email: email, password: password)
        .timeout(const Duration(seconds: 15));
  }

  Future<UserCredential> createUserWithEmail({
    required String email,
    required String password,
  }) async {
    AppLogger.i('FirebaseAuthDataSource', 'Iniciando createUserWithEmail...');
    return _auth
        .createUserWithEmailAndPassword(email: email, password: password)
        .timeout(const Duration(seconds: 15));
  }

  /// Updates the display name on the Firebase Auth user object.
  Future<void> updateDisplayName(String displayName) =>
      _auth.currentUser!.updateDisplayName(displayName);

  /// Signs out the current session.
  Future<void> signOut() => _auth.signOut();

  /// Signs in with Google.
  /// 
  /// Note: Requires google_sign_in package and platform-specific config.
  Future<UserCredential> signInWithGoogle() async {
    const tag = 'FirebaseAuthDataSource';
    AppLogger.i(tag, 'Iniciando signInWithGoogle...');
    
    final GoogleSignIn googleSignIn = GoogleSignIn();
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

    if (googleUser == null) {
      throw FirebaseAuthException(code: 'sign-in-canceled', message: 'El usuario canceló el inicio de sesión.');
    }

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final OAuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    return _auth.signInWithCredential(credential);
  }

  /// Signs in with Apple.
  Future<UserCredential> signInWithApple() async {
    const tag = 'FirebaseAuthDataSource';
    AppLogger.i(tag, 'Iniciando signInWithApple...');
    
    // Apple Sign-In requires a more complex flow or using a package like sign_in_with_apple.
    // For now, we use the Firebase manual credential approach which is most compatible.
    final appleProvider = AppleAuthProvider();
    return _auth.signInWithProvider(appleProvider);
  }

  /// Sends a password reset email.
  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email);
}
