// lib/domain/use_cases/auth/sign_out_use_case.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Signs out the current user.
///
/// Clears the Firebase Auth session and notifies all auth state listeners.
@injectable
final class SignOutUseCase implements NoParamsUseCase<Unit> {
  /// Creates [SignOutUseCase].
  const SignOutUseCase(this._authRepository);

  final IAuthRepository _authRepository;

  @override
  TaskEither<Failure, Unit> call() => _authRepository.signOut();
}
