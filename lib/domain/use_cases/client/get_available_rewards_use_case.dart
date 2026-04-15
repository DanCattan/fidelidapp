// lib/domain/use_cases/client/get_available_rewards_use_case.dart
// ─────────────────────────────────────────────────────────────────────────────
// Returns all currently redeemable [Reward]s across all active programs for
// a given commerce. Filters to active rewards with stock available.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/reward.dart';
import 'package:fidelidapp/domain/repositories/i_loyalty_program_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Input parameters for [GetAvailableRewardsUseCase].
class GetAvailableRewardsParams {
  /// Creates [GetAvailableRewardsParams].
  const GetAvailableRewardsParams({required this.commerceId});

  /// The commerce whose programs to scan for rewards.
  final String commerceId;
}

/// Returns all redeemable [Reward]s across all active programs for a commerce.
///
/// A reward is included if: [Reward.isActive] == true AND stock > 0 or -1 (unlimited).
@injectable
class GetAvailableRewardsUseCase
    implements UseCase<List<Reward>, GetAvailableRewardsParams> {
  /// Creates [GetAvailableRewardsUseCase].
  const GetAvailableRewardsUseCase(this._programRepository);

  final ILoyaltyProgramRepository _programRepository;

  @override
  TaskEither<Failure, List<Reward>> call(GetAvailableRewardsParams params) =>
      _programRepository
          .getProgramsByCommerce(params.commerceId)
          .map(
            (programs) => programs
                .where((p) => p.isActive)
                .expand((p) => p.rewards)
                .where((r) => r.isAvailable)
                .toList(),
          );
}
