// lib/domain/use_cases/commerce/create_loyalty_program_use_case.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/repositories/i_commerce_repository.dart';
import 'package:fidelidapp/domain/repositories/i_loyalty_program_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Parameters for [CreateLoyaltyProgramUseCase].
class CreateProgramParams {
  /// Creates [CreateProgramParams].
  const CreateProgramParams({
    required this.program,
    required this.commerceId,
    this.gamificationSettings,
  });

  /// The program to create.
  final LoyaltyProgram program;

  /// The commerce creating the program.
  final String commerceId;

  /// Gamification rules.
  final GamificationSettings? gamificationSettings;
}

/// Creates a new loyalty program for a commerce.
///
/// GUARD: Verifies the commerce has an active subscription before creating.
/// WHY: Even if the Firestore rules block the write, we give the user a clear
/// UI error without waiting for a permission-denied Firebase error.
@injectable
final class CreateLoyaltyProgramUseCase
    implements UseCase<LoyaltyProgram, CreateProgramParams> {
  /// Creates [CreateLoyaltyProgramUseCase].
  const CreateLoyaltyProgramUseCase(
    this._programRepository,
    this._commerceRepository,
  );

  final ILoyaltyProgramRepository _programRepository;
  final ICommerceRepository _commerceRepository;

  @override
  TaskEither<Failure, LoyaltyProgram> call(
    CreateProgramParams params,
  ) => _commerceRepository.getCommerce(params.commerceId).flatMap((commerce) {
    if (!commerce.hasActiveSubscription) {
      return TaskEither.left(const SubscriptionExpiredFailure());
    }

    // Si mandamos un gamification settings, actualizamos tambíen el comercio
    if (params.gamificationSettings != null) {
      _commerceRepository
          .updateCommerce(
            commerce.copyWith(
              gamificationSettings: params.gamificationSettings,
            ),
          )
          .run();
    }

    return _programRepository.createProgram(params.program);
  });
}
