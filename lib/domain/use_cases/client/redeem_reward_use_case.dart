// lib/domain/use_cases/client/redeem_reward_use_case.dart
// ─────────────────────────────────────────────────────────────────────────────
// SECURITY: Point deduction is performed atomically by a Cloud Function.
// This use case calls the Cloud Function — it does NOT write to Firestore
// directly. This prevents a malicious client from:
//  - Redeeming without spending points
//  - Redeeming while having insufficient points
//  - Manipulating stock count client-side
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

class RedeemRewardParams {
  /// Creates [RedeemRewardParams].
  const RedeemRewardParams({
    required this.qrToken,
    required this.rewardId,
    required this.programId,
    required this.commerceId,
    this.type = 'redeem',
  });

  /// The secure QR token provided by the client's scanner.
  final String qrToken;

  /// The reward being redeemed.
  final String rewardId;

  /// The loyalty program this reward belongs to.
  final String programId;

  /// Target Commerce associated to the program.
  final String commerceId;

  /// Transaction type: 'redeem' or 'donate'.
  final String type;
}

/// Initiates a reward redemption via the Cloud Function `processTransaction`.
///
/// Returns [Right(Unit)] on success. On failure, returns:
///  - [InsufficientPointsFailure] — client lacks required points
///  - [RewardOutOfStockFailure] — reward stock is exhausted
///  - [SubscriptionExpiredFailure] — the commerce's subscription is invalid
///  - [ServerFailure] — unexpected Cloud Function error
@injectable
final class RedeemRewardUseCase implements UseCase<Unit, RedeemRewardParams> {
  const RedeemRewardUseCase(this._functions);

  final FirebaseFunctions _functions;

  static const _tag = 'RedeemRewardUseCase';

  @override
  TaskEither<Failure, Unit> call(RedeemRewardParams params) =>
      TaskEither(() async {
        try {
          final callable = _functions.httpsCallable('processTransaction');
          await callable.call({
            'type': params.type,
            'qrToken': params.qrToken,
            'rewardId': params.rewardId,
            'programId': params.programId,
          });

          // Otorgar EXP extra localmente: omitido.
          // Cloud Functions validates constraints securely.

          return right(unit);
        } on FirebaseFunctionsException catch (e) {
          return left(_mapFunctionError(e));
        } on Exception catch (e) {
          AppLogger.e(_tag, 'Unexpected error', e);
          return left(const ServerFailure());
        }
      });

  Failure _mapFunctionError(FirebaseFunctionsException e) {
    return switch (e.code) {
      'failed-precondition' => const InsufficientPointsFailure(),
      'resource-exhausted' => const RewardOutOfStockFailure(),
      'permission-denied' => const SubscriptionExpiredFailure(),
      _ => ServerFailure(e.message ?? 'Error al canjear recompensa.'),
    };
  }
}
