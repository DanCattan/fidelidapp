// lib/domain/use_cases/auth/sign_in_use_case.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Parameters for [SignInUseCase].
class SignInParams {
  /// Creates [SignInParams].
  const SignInParams({required this.email, required this.password});

  /// User's email address.
  final String email;

  /// User's password.
  final String password;
}

/// Signs a user in with email and password.
///
/// Returns [Right<AppUser>] on success, or [Left<AuthFailure>] on failure.
@injectable
final class SignInUseCase implements UseCase<AppUser, SignInParams> {
  /// Creates [SignInUseCase].
  const SignInUseCase(this._authRepository);

  final IAuthRepository _authRepository;

  @override
  TaskEither<Failure, AppUser> call(SignInParams params) =>
      _authRepository.signInWithEmail(
        email: params.email,
        password: params.password,
      );
}
