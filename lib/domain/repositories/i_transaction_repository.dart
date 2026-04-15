// lib/domain/repositories/i_transaction_repository.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fpdart/fpdart.dart';

/// Contract for transaction history operations.
///
/// NOTE: Transactions are NEVER written from the client.
/// Writing is handled exclusively by Cloud Functions (processTransaction).
/// This repository provides READ access only from the client side.
abstract interface class ITransactionRepository {
  /// Fetches a paginated list of transactions for a given [clientId].
  TaskEither<Failure, List<LoyaltyTransaction>> getClientTransactions({
    required String clientId,
    int limit = 20,
    LoyaltyTransaction? lastTransaction,
  });

  /// Fetches transactions for a commerce (analytics).
  TaskEither<Failure, List<LoyaltyTransaction>> getCommerceTransactions({
    required String commerceId,
    int limit = 50,
    LoyaltyTransaction? lastTransaction,
  });
}
