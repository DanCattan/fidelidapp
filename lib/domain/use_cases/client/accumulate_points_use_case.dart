// lib/domain/use_cases/client/accumulate_points_use_case.dart
// ─────────────────────────────────────────────────────────────────────────────
// Records a point-earn transaction by invoking the `processTransaction`
// Cloud Function directly.
//
// WHY via Cloud Function (not Firestore directly):
//  The Cloud Function atomically writes the transaction doc AND increments
//  client.totalPoints in a single server-side batch. This prevents:
//   - Race conditions from concurrent point updates
//   - Client-side point manipulation (the function validates the program rules)
//   - Partial writes (if one Firestore write succeeds but the other fails)
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_functions/cloud_functions.dart';
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Input parameters for [AccumulatePointsUseCase].
class AccumulatePointsParams {
  /// Creates [AccumulatePointsParams].
  const AccumulatePointsParams({
    required this.qrToken,
    required this.programId,
    required this.commerceId,
    required this.points,
    this.description = '',
  });

  /// The secure QR token provided by the client.
  final String qrToken;

  /// The loyalty program being credited.
  final String programId;

  /// The commerce issuing the points.
  final String commerceId;

  /// Number of points to add (must be positive).
  final int points;

  /// Optional description (e.g. "Purchase #1234").
  final String description;
}

/// Result of [AccumulatePointsUseCase].
class AccumulatePointsResult {

  factory AccumulatePointsResult.fromJson(Map<String, dynamic> json) =>
      AccumulatePointsResult(
        clientId: json['clientId'] as String? ?? '',
        transactionId: json['transactionId'] as String? ?? '',
        newTotal: (json['newTotal'] as num?)?.toInt() ?? 0,
        triggeredGift: json['triggeredGift'] as Map<String, dynamic>?,
      );
  const AccumulatePointsResult({
    required this.clientId,
    required this.transactionId,
    required this.newTotal,
    this.triggeredGift,
  });

  final String clientId;
  final String transactionId;
  final int newTotal;
  final Map<String, dynamic>? triggeredGift;
}

/// Calls the `processTransaction` Cloud Function to earn points.
@injectable
class AccumulatePointsUseCase
    implements UseCase<AccumulatePointsResult, AccumulatePointsParams> {
  /// Creates [AccumulatePointsUseCase].
  const AccumulatePointsUseCase(this._functions);

  final FirebaseFunctions _functions;

  static const _tag = 'AccumulatePointsUseCase';

  @override
  TaskEither<Failure, AccumulatePointsResult> call(
    AccumulatePointsParams params,
  ) =>
      TaskEither(() async {
        try {
          AppLogger.i(_tag,
              'Calling processTransaction with token: ${params.qrToken.hashCode} (length: ${params.qrToken.length})');
          final callable = _functions.httpsCallable('processTransaction');
          final result = await callable.call<Map<String, dynamic>>({
            'qrToken': params.qrToken,
            'programId': params.programId,
            'commerceId': params.commerceId,
            'pointsAmount': params.points,
            'type': 'earn',
            'description': params.description,
          });

          final data = result.data;
          final out = AccumulatePointsResult.fromJson(data);

          AppLogger.i(
            _tag,
            'Points earned: ${params.points} securely for client ${out.clientId}',
          );
          return right(out);
        } on FirebaseFunctionsException catch (e) {
          AppLogger.e(_tag, 'processTransaction failed: ${e.code}', e);
          return left(ServerFailure('Error al acumular puntos: ${e.message}'));
        } on Exception catch (e) {
          AppLogger.e(_tag, 'Unexpected error', e);
          return left(ServerFailure('Error inesperado: $e'));
        }
      });
}
