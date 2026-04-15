// lib/domain/use_cases/auth/get_current_user_use_case.dart
// ─────────────────────────────────────────────────────────────────────────────
// Returns the currently authenticated [AppUser], or fails if unauthenticated.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/repositories/i_auth_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Returns the currently authenticated [AppUser].
///
/// Returns [AuthFailure] if there is no active session.
@injectable
class GetCurrentUserUseCase implements UseCase<AppUser, NoParams> {
  /// Creates [GetCurrentUserUseCase].
  const GetCurrentUserUseCase(this._authRepository);

  final IAuthRepository _authRepository;

  @override
  TaskEither<Failure, AppUser> call(NoParams params) =>
      _authRepository.getCurrentUser();
}
