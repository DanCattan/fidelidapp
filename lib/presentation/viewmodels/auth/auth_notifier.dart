// lib/presentation/viewmodels/auth/auth_notifier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Riverpod AsyncNotifier for authentication state.
//
// The [authProvider] emits [AsyncValue<AppUser?>] which the router
// reads to determine navigation guards (auth redirect).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_in_use_case.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_in_with_apple_use_case.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_in_with_google_use_case.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_out_use_case.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_up_use_case.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_notifier.g.dart';

/// ViewModel for authentication state.
@riverpod
class AuthNotifier extends _$AuthNotifier {
  @override
  Stream<AppUser?> build() {
    final repo = getIt<IAuthRepository>();
    return repo.authStateChanges.distinct();
  }

  /// Signs the user in.
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final useCase = getIt<SignInUseCase>();
    final result = await useCase(
      SignInParams(email: email, password: password),
    ).run();
    return result.fold((failure) => failure.message, (_) => null);
  }

  /// Registers a new user.
  Future<String?> signUp(SignUpParams params) async {
    final useCase = getIt<SignUpUseCase>();
    final result = await useCase(params).run();
    return result.fold((failure) => failure.message, (_) => null);
  }

  /// Signs out.
  Future<void> signOut() async {
    final useCase = getIt<SignOutUseCase>();
    await useCase().run();
  }

  /// Signs in with Google account.
  Future<String?> signInWithGoogle() async {
    final useCase = getIt<SignInWithGoogleUseCase>();
    final result = await useCase(const NoParams()).run();
    return result.fold((failure) => failure.message, (_) => null);
  }

  /// Signs in with Apple account.
  Future<String?> signInWithApple() async {
    final useCase = getIt<SignInWithAppleUseCase>();
    final result = await useCase(const NoParams()).run();
    return result.fold((failure) => failure.message, (_) => null);
  }

  /// DEV ONLY: Updates the user's role and initializes profile.
  Future<void> updateRole(String userId, String newRole) async {
    final firestore = getIt<FirebaseFirestore>();
    final firebaseAuth = FirebaseAuth.instance;
    final currentUser = firebaseAuth.currentUser;

    final userInState = state.value;
    final email = userInState?.email ?? currentUser?.email ?? '';
    final displayName =
        userInState?.displayName ?? currentUser?.displayName ?? 'Usuario';

    // 1. Ensure user doc exists with the new role and basic metadata.
    await firestore.collection('users').doc(userId).set({
      'id': userId,
      'role': newRole,
      'display_name': displayName,
      'email': email,
      'has_completed_onboarding': false,
    }, SetOptions(merge: true));

    final now = DateTime.now().toUtc().toIso8601String();

    if (newRole == 'commerce') {
      final commerceRef = firestore.collection('commerces').doc(userId);
      final commerceDoc = await commerceRef.get();

      if (!commerceDoc.exists || commerceDoc.data()!['name'] == 'Usuario') {
        // Fallback for name if displayName is still generic
        final resolvedName = (displayName == 'Usuario' || displayName.isEmpty)
            ? (email.isNotEmpty ? email.split('@').first : 'Mi Comercio')
            : displayName;

        final batch = firestore.batch();
        batch.set(commerceRef, {
          'id': userId,
          'owner_id': userId,
          'name': resolvedName,
          'category': 'General',
                ...(!commerceDoc.exists
                ? {
                    'subscription_status': 'active',
                    'subscription_tier': 'lite',
                    'subscription_expiry': DateTime.now()
                        .add(const Duration(days: 3650)) // 10 years for testing Lite
                        .toUtc()
                        .toIso8601String(),
                    'created_at': now,
                  }
                : {}),
          'accepts_donations': false,
          'has_points_system': true,
          'is_mock': false,
        }, SetOptions(merge: true));

        // Create a default program if it doesn't have any
        final programs = await firestore
            .collection('loyalty_programs')
            .where('commerce_id', isEqualTo: userId)
            .limit(1)
            .get();

        if (programs.docs.isEmpty) {
          final programRef = firestore.collection('loyalty_programs').doc();
          batch.set(programRef, {
            'id': programRef.id,
            'commerce_id': userId,
            'name': 'Programa Principal',
            'description': 'Programa de fidelización de $resolvedName',
            'points_per_unit': 1,
            'stamp_amount': 10,
            'is_active': true,
            'created_at': now,
            'is_mock': false,
          });
        }
        await batch.commit();
      }
    } else if (newRole == 'client') {
      final clientRef = firestore.collection('clients').doc(userId);
      final clientDoc = await clientRef.get();
      if (!clientDoc.exists) {
        await clientRef.set({
          'id': userId,
          'user_id': userId,
          'display_name': displayName,
          'email': email,
          'total_points': 0,
          'tier': 'bronze',
          'joined_at': now,
          'is_mock': false,
        });
      }
    }

    ref.invalidateSelf();
  }

  /// Updates the user's profile across Auth, 'users', and role-specific collections ('clients' or 'commerces').
  Future<String?> updateUserProfile({
    required String uid,
    required Map<String, dynamic> data,
    String? photoUrl,
    String? currentRole,
  }) async {
    try {
      final firestore = getIt<FirebaseFirestore>();
      final firebaseAuth = FirebaseAuth.instance;
      final fbUser = firebaseAuth.currentUser;

      if (fbUser == null || fbUser.uid != uid) return 'Usuario no autenticado.';

      // 1. Update FirebaseAuth Profile
      if (data.containsKey('display_name')) {
        await fbUser.updateDisplayName(data['display_name']);
      }
      if (photoUrl != null) {
        await fbUser.updatePhotoURL(photoUrl);
      }

      final batch = firestore.batch();
      final now = DateTime.now().toUtc().toIso8601String();

      // Base user updates
      final userUpdates = {
        ...data,
        if (photoUrl != null) 'photo_url': photoUrl,
        'updated_at': now,
      };
      batch.update(firestore.collection('users').doc(uid), userUpdates);

      // Role-specific updates
      final role = currentRole ?? state.value?.role.name;
      if (role == 'client') {
        final clientUpdates = {
          if (data.containsKey('display_name')) 'display_name': data['display_name'],
          if (data.containsKey('first_name')) 'first_name': data['first_name'],
          if (data.containsKey('last_name')) 'last_name': data['last_name'],
          if (data.containsKey('phone')) 'phone': data['phone'],
          if (data.containsKey('birth_date')) 'birth_date': data['birth_date'],
          if (photoUrl != null) 'photo_url': photoUrl,
        };
        // Uses set with merge to ensure no errors if the document wasn't fully created
        batch.set(firestore.collection('clients').doc(uid), clientUpdates, SetOptions(merge: true));
      } else if (role == 'commerce') {
        // Just sync display name and photo just in case
        final commerceUpdates = {
          if (data.containsKey('display_name')) 'owner_name': data['display_name'],
        };
        batch.set(firestore.collection('commerces').doc(uid), commerceUpdates, SetOptions(merge: true));
      }

      await batch.commit();
      ref.invalidateSelf();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Permanently deletes the user's account and all associated Firestore data.
  /// Requires recent authentication — will throw [FirebaseAuthException] with
  /// code `requires-recent-login` if the session is stale.
  Future<void> deleteAccount() async {
    final firestore = getIt<FirebaseFirestore>();
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final uid = currentUser.uid;
    final batch = firestore.batch();

    // Delete primary user documents
    batch.delete(firestore.collection('users').doc(uid));
    batch.delete(firestore.collection('clients').doc(uid));
    batch.delete(firestore.collection('commerces').doc(uid));

    await batch.commit();

    // Delete Firebase Auth account (may throw requires-recent-login)
    await currentUser.delete();

    // Auth state stream will emit null → router redirects to login
    ref.invalidateSelf();
  }

  /// Marks the current user's onboarding as completed in Firestore.
  Future<void> completeOnboarding() async {
    final user = state.value;
    if (user == null) return;

    final firestore = getIt<FirebaseFirestore>();
    await firestore.collection('users').doc(user.id).update({
      'has_completed_onboarding': true,
    });
    
    // Invalidate state to trigger router re-evaluation
    ref.invalidateSelf();
  }
}
