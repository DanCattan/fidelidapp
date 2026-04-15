// lib/domain/use_cases/auth/sign_in_with_google_use_case.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Signs a user in with Google.
@injectable
final class SignInWithGoogleUseCase implements UseCase<AppUser, NoParams> {
  const SignInWithGoogleUseCase(this._authRepository);

  final IAuthRepository _authRepository;

  @override
  TaskEither<Failure, AppUser> call(NoParams params) =>
      _authRepository.signInWithGoogle();
}
