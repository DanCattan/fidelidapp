// lib/domain/repositories/i_loyalty_program_repository.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:fpdart/fpdart.dart';

/// Contract for loyalty program CRUD operations.
abstract interface class ILoyaltyProgramRepository {
  /// Fetches all programs for a given [commerceId].
  TaskEither<Failure, List<LoyaltyProgram>> getProgramsByCommerce(
    String commerceId,
  );

  /// Creates a new loyalty program.
  TaskEither<Failure, LoyaltyProgram> createProgram(LoyaltyProgram program);

  /// Updates an existing program.
  TaskEither<Failure, LoyaltyProgram> updateProgram(LoyaltyProgram program);

  /// Soft-deletes (deactivates) a program.
  TaskEither<Failure, Unit> deactivateProgram(String programId);

  /// Returns all active programs available to a client.
  TaskEither<Failure, List<LoyaltyProgram>> getActivePrograms();
}
