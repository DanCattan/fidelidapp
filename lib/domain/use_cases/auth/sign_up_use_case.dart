// lib/domain/use_cases/auth/sign_up_use_case.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Parameters for [SignUpUseCase].
class SignUpParams {
  /// Creates [SignUpParams].
  const SignUpParams({
    required this.email,
    required this.password,
    required this.displayName,
    required this.role,
  });

  /// User's email address.
  final String email;

  /// User's password (must meet firebase password policy).
  final String password;

  /// Display name shown in the UI.
  final String displayName;

  /// The role this user is registering as.
  final UserRole role;
}

/// Registers a new user and creates their domain profile.
///
/// Orchestrates: Firebase Auth account creation + Firestore profile write
/// (both handled atomically in the repository implementation).
@injectable
final class SignUpUseCase implements UseCase<AppUser, SignUpParams> {
  /// Creates [SignUpUseCase].
  const SignUpUseCase(this._authRepository);

  final IAuthRepository _authRepository;

  @override
  TaskEither<Failure, AppUser> call(SignUpParams params) =>
      _authRepository.signUp(
        email: params.email,
        password: params.password,
        displayName: params.displayName,
        role: params.role,
      );
}
