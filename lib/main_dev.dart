import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/core/env/app_environment.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/core/utils/data_seeder.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_in_use_case.dart';
import 'package:fidelidapp/domain/use_cases/auth/sign_up_use_case.dart';
import 'package:fidelidapp/main_common.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// DEV flavor entry point.
/// Run with: flutter run -t lib/main_dev.dart --flavor dev
void main() async {
  // 1. Run the standard bootstrap, which sets up Firebase, DI, etc.
  // Note: mainCommon runs `runApp` synchronously, but we can still execute async code before it if we don't start the UI yet.
  // Actually, mainCommon starts the UI. So it's better to provide a callback, or we can just run it after since the DI is ready.
  // Due to Riverpod and Flutter lifecycle, we shouldn't block the UI thread, but we can do a fire-and-forget setup.

  // To keep it simple and safe for Riverpod, we'll run mainCommon as usual.
  // The DI is initialized *inside* mainCommon. We need to await mainCommon but since it calls runApp inside,
  // we will extract the DI init or just depend on a small delay.

  // A cleaner approach: mainCommon is an async function (though runApp is sync).
  // Let's await mainCommon. Once it's done, DI is ready.
  await mainCommon(AppEnvironment.dev);

  // 2. Fire and forget seeding routine
  _bootstrapDevEnvironment();
}

Future<void> _bootstrapDevEnvironment() async {
  const testEmail = 'dan.cattang@gmail.com';
  const testPassword = 'Cattan80!';
  const testName = 'Dan Cattang (Dev)';
  // password requires special caracters, numbers and upper/lower case.
  // Added ! to Cattan80 for signup requirements.

  try {
    // Check if the user is already logged in with another account.
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      AppLogger.i('DevBootstrap', 'Session explicitly active for ${currentUser.email}. Executing mock Dev injection anyway to ensure UI states render correctly.');
    }

    // Emulators are connected in mainCommon. We can sign-in immediately.
    final signInUc = getIt<SignInUseCase>();
    final signUpUc = getIt<SignUpUseCase>();

    AppLogger.i('DevBootstrap', 'Attempting to sign in dev user...');

    final signInResult = await signInUc(
      const SignInParams(email: testEmail, password: testPassword),
    ).run();

    signInResult.fold(
      (failure) async {
        // If sign in fails, try signing up
        AppLogger.i(
          'DevBootstrap',
          'Sign in failed, attempting to register dev user...',
        );
        final signUpResult = await signUpUc(
          const SignUpParams(
            email: testEmail,
            password: testPassword,
            displayName: testName,
            role: UserRole.commerce, // Force commerce role for dev testing
          ),
        ).run();

        signUpResult.fold(
          (f) => AppLogger.e(
            'DevBootstrap',
            'Failed to sign up dev user: ${f.message}',
          ),
          (_) async {
            AppLogger.i(
              'DevBootstrap',
              'Dev user registered successfully. Seeding data...',
            );

            // Sign in again to get the user session active
            final newSignInResult = await signInUc(
              const SignInParams(email: testEmail, password: testPassword),
            ).run();

            newSignInResult.fold(
              (f) => AppLogger.e(
                'DevBootstrap',
                'Failed to sign in after registration',
              ),
              (user) async {
                AppLogger.i(
                  'DevBootstrap',
                  'Logged in successfully. Setting up history...',
                );
                // Also ensure the firestore document exists
                final firestore = FirebaseFirestore.instance;
                await firestore.collection('clients').doc(user.id).set({
                  'user_id': user.id,
                  'email': testEmail,
                  'display_name': testName,
                  'joined_at': DateTime.now().toUtc().toIso8601String(),
                  'is_mock': true,
                }, SetOptions(merge: true));

                // Seed the history!
                await DataSeeder.seedClientHistory(user.id);
                AppLogger.i(
                  'DevBootstrap',
                  'Dev environment is fully initialized!',
                );
              },
            );
          },
        );
      },
      (user) async {
        AppLogger.i(
          'DevBootstrap',
          'Dev user already exists and is logged in. ID: ${user.id}',
        );

        // Ensure the db role is commerce so we don't get blocked by Firestore Rules
        // when trying to save or edit loyalty programs. 
        // NOTE: Commented out to allow testing as 'client' without auto-switching back.
        final firestore = FirebaseFirestore.instance;
        /*
        await firestore.collection('users').doc(user.id).set({
          'id': user.id,
          'user_id': user.id,
          'role': 'commerce',
        }, SetOptions(merge: true));
        */

        // Ensure the client profile has the correct fields for the UI to find it
        await firestore.collection('clients').doc(user.id).set({
          'user_id': user.id,
          'email': user.email,
          'display_name': user.displayName,
          'joined_at': DateTime.now().toUtc().toIso8601String(),
        }, SetOptions(merge: true));
      },
    );
  } catch (e) {
    AppLogger.e('DevBootstrap', 'Error during dev bootstrapping', e);
  }
}
