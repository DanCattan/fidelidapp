// lib/domain/use_cases/commerce/update_loyalty_program_use_case.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fidelidapp/domain/repositories/i_commerce_repository.dart';
import 'package:fidelidapp/domain/repositories/i_loyalty_program_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Parameters for [UpdateLoyaltyProgramUseCase].
class UpdateProgramParams {
  /// Creates [UpdateProgramParams].
  const UpdateProgramParams({
    required this.program,
    required this.commerceId,
    this.gamificationSettings,
  });

  /// The program to update.
  final LoyaltyProgram program;

  /// The commerce updating the program.
  final String commerceId;

  /// Gamification rules.
  final GamificationSettings? gamificationSettings;
}

/// Updates an existing loyalty program for a commerce.
///
/// GUARD: Verifies the commerce has an active subscription before updating.
@injectable
final class UpdateLoyaltyProgramUseCase
    implements UseCase<LoyaltyProgram, UpdateProgramParams> {
  /// Creates [UpdateLoyaltyProgramUseCase].
  const UpdateLoyaltyProgramUseCase(
    this._programRepository,
    this._commerceRepository,
  );

  final ILoyaltyProgramRepository _programRepository;
  final ICommerceRepository _commerceRepository;

  @override
  TaskEither<Failure, LoyaltyProgram> call(UpdateProgramParams params) =>
      _commerceRepository.getCommerce(params.commerceId).flatMap((commerce) {
        if (!commerce.hasActiveSubscription) {
          return TaskEither.left(const SubscriptionExpiredFailure());
        }

        // Prepare the program update task
        final updateProgramTask = _programRepository.updateProgram(params.program);

        // If we need to sync settings/color, we chain the commerce update first
        if (params.gamificationSettings != null || params.program.brandColor != null) {
          return _commerceRepository
              .updateCommerce(
                commerce.copyWith(
                  gamificationSettings: params.gamificationSettings,
                  brandColor: params.program.brandColor,
                ),
              )
              .flatMap((_) => updateProgramTask);
        }

        return updateProgramTask;
      });
}
