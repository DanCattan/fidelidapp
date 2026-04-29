// lib/data/repositories/auth_repository_impl.dart
// ─────────────────────────────────────────────────────────────────────────────
// Concrete implementation of [IAuthRepository].
//
// This is the ONLY place Firebase Auth exceptions are caught and converted
// to domain [Failure] types. The domain layer has zero knowledge of Firebase.
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/data/datasources/remote/firebase_auth_datasource.dart';
import 'package:fidelidapp/data/models/user_dto.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Firebase-backed implementation of [IAuthRepository].
@LazySingleton(as: IAuthRepository)
final class AuthRepositoryImpl implements IAuthRepository {
  /// Creates [AuthRepositoryImpl].
  const AuthRepositoryImpl(this._authDataSource, this._firestore);

  final FirebaseAuthDataSource _authDataSource;
  final FirebaseFirestore _firestore;

  static const String _tag = 'AuthRepo';

  // ── Auth State Stream ──────────────────────────────────────────────────────
  @override
  get authStateChanges =>
      _authDataSource.authStateChanges.asyncExpand((firebaseUser) {
        if (firebaseUser == null) return Stream.value(null);

        // Listen to the user's Firestore document for real-time role changes
        return _firestore
            .collection('users')
            .doc(firebaseUser.uid)
            .snapshots()
            .map((doc) {
              if (doc.exists && doc.data() != null) {
                final raw = _normalizeUserData(doc.data()!, firebaseUser.uid);
                return UserDto.fromJson(raw).toEntity();
              }

              // Fallback if doc doesn't exist yet
              return AppUser(
                id: firebaseUser.uid,
                email: firebaseUser.email ?? '',
                displayName:
                    firebaseUser.displayName ??
                    firebaseUser.email?.split('@').first ??
                    'Usuario',
                role: UserRole.client,
                createdAt: DateTime.now(),
                hasCompletedOnboarding: true,
              );
            });
      });

  // ── getCurrentUser ─────────────────────────────────────────────────────────
  @override
  TaskEither<Failure, AppUser> getCurrentUser() => TaskEither(() async {
    final firebaseUser = _authDataSource.currentUser;
    if (firebaseUser == null) {
      return left(const AuthFailure('No hay sesión activa.'));
    }
    try {
      final doc = await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .get(const GetOptions(source: Source.serverAndCache));
      if (doc.exists && doc.data() != null) {
        return right(
          UserDto.fromJson(
            _normalizeUserData(doc.data()!, firebaseUser.uid),
          ).toEntity(),
        );
      }
    } on Exception catch (e) {
      AppLogger.w(_tag, 'Firestore doc fetch failed, using Auth fallback: $e');
    }
    // Fallback: build AppUser from Firebase Auth when Firestore doc is missing.
    AppLogger.w(
      _tag,
      'No Firestore doc for ${firebaseUser.uid} — using Firebase Auth data',
    );
    return right(
      AppUser(
        id: firebaseUser.uid,
        email: firebaseUser.email ?? '',
        displayName:
            firebaseUser.displayName ??
            firebaseUser.email?.split('@').first ??
            'Usuario',
        role: UserRole.client,
        createdAt: DateTime.now(),
        hasCompletedOnboarding: true,
      ),
    );
  });

  // ── signInWithEmail ────────────────────────────────────────────────────────
  @override
  TaskEither<Failure, AppUser> signInWithEmail({
    required String email,
    required String password,
  }) => TaskEither(() async {
    try {
      final credential = await _authDataSource.signInWithEmail(
        email: email,
        password: password,
      );
      AppLogger.i(_tag, 'User signed in: ${credential.user?.uid}');
      return getCurrentUser().run();
    } on TimeoutException catch (_) {
      AppLogger.w(_tag, 'Timeout en signIn');
      return left(
        const NetworkFailure(
          'La conexión ha tardado demasiado. Revisa tu internet.',
        ),
      );
    } on FirebaseAuthException catch (e) {
      return left(_mapAuthException(e));
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'signIn unexpected error', e, st);
      return left(const ServerFailure());
    }
  });

  // ── signUp ─────────────────────────────────────────────────────────────────
  @override
  TaskEither<Failure, AppUser> signUp({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
  }) => TaskEither(() async {
    try {
      final credential = await _authDataSource.createUserWithEmail(
        email: email,
        password: password,
      );
      await _authDataSource.updateDisplayName(displayName);

      final uid = credential.user!.uid;
      final now = DateTime.now().toUtc().toIso8601String();

      final userDto = UserDto(
        id: uid,
        email: email,
        displayName: displayName,
        role: role.value,
        createdAt: now,
        hasCompletedOnboarding: false,
      );

      // Batch write: user doc + role-specific profile in one atomic op.
      final batch = _firestore.batch();

      batch.set(_firestore.collection('users').doc(uid), userDto.toJson());

      if (role == UserRole.client) {
        batch.set(_firestore.collection('clients').doc(uid), {
          'id': uid,
          'user_id': uid,
          'display_name': displayName,
          'email': email,
          'total_points': 0,
          'tier': 'bronze',
          'joined_at': now,
        });
      } else if (role == UserRole.commerce) {
        // Initialize basic commerce profile
        // They can update logo, category and details later via settings
        batch.set(_firestore.collection('commerces').doc(uid), {
          'id': uid,
          'owner_id': uid,
          'name': displayName,
          'category': 'General',
          'subscription_status': 'active',
          'subscription_expiry': DateTime.now()
              .add(const Duration(days: 14))
              .toUtc()
              .toIso8601String(),
          'created_at': now,
          'accepts_donations': false,
          'has_points_system': false,
          'cooldown_minutes': 1,
        });

        // Initialize a default Loyalty Program for the commerce
        final programRef = _firestore.collection('loyalty_programs').doc();
        batch.set(programRef, {
          'id': programRef.id,
          'commerce_id': uid,
          'name': 'Programa Principal',
          'description': 'Programa de fidelización de $displayName',
          'points_per_unit': 1,
          'stamp_amount': 10,
          'is_active': true,
          'created_at': now,
          // 'brand_color', 'logo_url', 'stamp_icon' left as null/default
        });
      }

      await batch.commit();
      AppLogger.i(_tag, 'User registered: $uid as ${role.name}');
      return right(userDto.toEntity());
    } on TimeoutException catch (_) {
      AppLogger.w(_tag, 'Timeout en signUp');
      return left(
        const NetworkFailure(
          'La conexión ha tardado demasiado. Revisa tu internet.',
        ),
      );
    } on FirebaseAuthException catch (e) {
      return left(_mapAuthException(e));
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'signUp unexpected error', e, st);
      return left(const ServerFailure());
    }
  });

  // ── signOut ────────────────────────────────────────────────────────────────
  @override
  TaskEither<Failure, Unit> signOut() => TaskEither(() async {
    try {
      await _authDataSource.signOut();
      AppLogger.i(_tag, 'User signed out');
      return right(unit);
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'signOut error', e, st);
      return left(const ServerFailure());
    }
  });

  // ── sendPasswordResetEmail ─────────────────────────────────────────────────
  @override
  TaskEither<Failure, Unit> sendPasswordResetEmail(String email) =>
      TaskEither(() async {
        try {
          await _authDataSource.sendPasswordResetEmail(email);
          return right(unit);
        } on FirebaseAuthException catch (e) {
          return left(_mapAuthException(e));
        }
      });

  // ── signInWithGoogle ───────────────────────────────────────────────────────
  @override
  TaskEither<Failure, AppUser> signInWithGoogle() => TaskEither(() async {
    try {
      final credential = await _authDataSource.signInWithGoogle();
      return _handleSocialSignInResult(credential);
    } on FirebaseAuthException catch (e) {
      return left(_mapAuthException(e));
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'signInWithGoogle error', e, st);
      return left(const ServerFailure());
    }
  });

  // ── signInWithApple ────────────────────────────────────────────────────────
  @override
  TaskEither<Failure, AppUser> signInWithApple() => TaskEither(() async {
    try {
      final credential = await _authDataSource.signInWithApple();
      return _handleSocialSignInResult(credential);
    } on FirebaseAuthException catch (e) {
      return left(_mapAuthException(e));
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'signInWithApple error', e, st);
      return left(const ServerFailure());
    }
  });

  /// Logic to ensure Firestore doc exists after social sign in.
  Future<Either<Failure, AppUser>> _handleSocialSignInResult(UserCredential credential) async {
    final user = credential.user;
    if (user == null) {
      AppLogger.e(_tag, 'Social Sign-In: User is null after credential sign-in.');
      return left(const AuthFailure('Error al obtener usuario.'));
    }

    AppLogger.i(_tag, 'Handling social sign-in for UID: ${user.uid} (${user.email})');

    // Check if Firestore document exists
    final doc = await _firestore.collection('users').doc(user.uid).get();
    
    if (!doc.exists) {
      AppLogger.i(_tag, 'User ${user.uid} does not exist in Firestore. Initializing new CLIENT profile.');
      
      // Initialize a new default Client profile for social logins
      final now = DateTime.now().toUtc().toIso8601String();
      final displayName = user.displayName ?? user.email?.split('@').first ?? 'Invitado';
      
      final userDto = UserDto(
        id: user.uid,
        email: user.email ?? '',
        displayName: displayName,
        role: UserRole.client.value, // This MUST be 'client'
        createdAt: now,
        hasCompletedOnboarding: false,
      );

      final batch = _firestore.batch();
      
      AppLogger.i(_tag, 'Batch: Setting users/${user.uid} with role: ${userDto.role}');
      batch.set(_firestore.collection('users').doc(user.uid), userDto.toJson());
      
      AppLogger.i(_tag, 'Batch: Creating clients/${user.uid} document');
      batch.set(_firestore.collection('clients').doc(user.uid), {
        'id': user.uid,
        'user_id': user.uid,
        'display_name': displayName,
        'email': user.email ?? '',
        'total_points': 0,
        'tier': 'bronze',
        'joined_at': now,
      });

      try {
        await batch.commit();
        AppLogger.i(_tag, 'Successfully created new client profile for social user ${user.uid}');
      } on Exception catch (e, st) {
        AppLogger.e(_tag, 'Failed to create social user profile in Firestore', e, st);
        return left(const ServerFailure('Error al crear perfil de usuario.'));
      }

      return right(userDto.toEntity());
    }

    AppLogger.i(_tag, 'User ${user.uid} already has a Firestore profile. Fetching existing data.');
    
    // Doc exists, fetch normally
    return getCurrentUser().run();
  }

  // ── Error Mapping ──────────────────────────────────────────────────────────
  /// Maps Firebase Auth error codes to typed domain [Failure]s.
  ///
  /// WHY: Firebase error codes are undocumented strings. Centralizing the
  /// mapping here means the rest of the app uses typed failure objects and
  /// never parses error code strings.
  Failure _mapAuthException(FirebaseAuthException e) {
    AppLogger.w(_tag, 'FirebaseAuthException: ${e.code}');
    return switch (e.code) {
      'user-not-found' || 'wrong-password' || 'invalid-credential' =>
        const AuthFailure('Email o contraseña incorrectos.'),
      'email-already-in-use' => const AuthFailure(
        'Este email ya está registrado.',
      ),
      'weak-password' => const AuthFailure(
        'La contraseña debe tener al menos 8 caracteres.',
      ),
      'network-request-failed' => const NetworkFailure(),
      'too-many-requests' => const AuthFailure(
        'Demasiados intentos. Intenta más tarde.',
      ),
      _ => AuthFailure(e.message ?? 'Error de autenticación.'),
    };
  }

  /// Normalizes raw Firestore data before passing to [UserDto.fromJson].
  ///
  /// – Converts Firestore [Timestamp] → ISO 8601 string for `created_at`
  /// – Provides safe fallbacks for nullable String fields (the generated
  ///   code does hard `as String` casts that throw on null values)
  /// – Injects the Firebase Auth `id` field
  static Map<String, dynamic> _normalizeUserData(
    Map<String, dynamic> data,
    String uid,
  ) {
    final raw = Map<String, dynamic>.from(data);

    // Timestamp → ISO string
    if (raw['created_at'] is Timestamp) {
      raw['created_at'] = (raw['created_at'] as Timestamp)
          .toDate()
          .toIso8601String();
    }
    raw['created_at'] ??= DateTime.now().toIso8601String();

    // Guard required String fields against null (Console-created docs may omit them)
    raw['display_name'] ??= (raw['email'] != null && raw['email'].toString().isNotEmpty)
        ? raw['email'].toString().split('@').first
        : 'Invitado';
    raw['email'] ??= '';
    raw['role'] ??= 'client';

    raw['id'] = uid;
    return raw;
  }
}
