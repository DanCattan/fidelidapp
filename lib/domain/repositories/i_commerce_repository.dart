// lib/domain/repositories/i_commerce_repository.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fpdart/fpdart.dart';

/// Contract for commerce profile operations.
abstract interface class ICommerceRepository {
  /// Fetches the [Commerce] profile for the given [commerceId].
  TaskEither<Failure, Commerce> getCommerce(String commerceId);

  /// Streams real-time updates for a commerce profile.
  Stream<Commerce> watchCommerce(String commerceId);

  /// Creates a new [Commerce] profile after registration.
  TaskEither<Failure, Commerce> createCommerce(Commerce commerce);

  /// Updates mutable fields of a [Commerce].
  TaskEither<Failure, Commerce> updateCommerce(Commerce commerce);

  /// Increment or decrement the likes count of a [Commerce].
  TaskEither<Failure, Unit> toggleLike(String commerceId, {required bool increment});
}
