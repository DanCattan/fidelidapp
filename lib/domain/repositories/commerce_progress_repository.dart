// lib/domain/repositories/commerce_progress_repository.dart
// ─────────────────────────────────────────────────────────────────────────────
// Abstract contract for user gamification progress operations.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fpdart/fpdart.dart';

/// Handles gamification and progress interactions between a client and a commerce.
abstract class CommerceProgressRepository {
  /// Fetches a user's progress for a specific commerce.
  /// If it doesn't exist, it typically returns a default `CommerceProgress`
  /// initialized at zero/bronze.
  Future<Either<Failure, CommerceProgress>> getProgress({
    required String clientId,
    required String commerceId,
  });

  /// Increments experience points and recalculates tier if necessary.
  /// Also updates the raw stamp count.
  ///
  /// Typically called by backend/cloud functions, but simulated here.
  Future<Either<Failure, void>> updateProgress(CommerceProgress progress);
}
