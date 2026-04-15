// lib/domain/use_cases/client/get_transaction_history_use_case.dart
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/repositories/i_transaction_repository.dart';
import 'package:fidelidapp/domain/use_cases/use_case.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Parameters for [GetTransactionHistoryUseCase].
class GetHistoryParams {
  /// Creates [GetHistoryParams].
  const GetHistoryParams({
    required this.clientId,
    this.limit = 20,
    this.lastTransaction,
  });

  /// The client whose history we're fetching.
  final String clientId;

  /// Page size.
  final int limit;

  /// Cursor for pagination (start after this transaction).
  final LoyaltyTransaction? lastTransaction;
}

/// Fetches a paginated transaction history for a client.
@injectable
final class GetTransactionHistoryUseCase
    implements UseCase<List<LoyaltyTransaction>, GetHistoryParams> {
  /// Creates [GetTransactionHistoryUseCase].
  const GetTransactionHistoryUseCase(this._transactionRepository);

  final ITransactionRepository _transactionRepository;

  @override
  TaskEither<Failure, List<LoyaltyTransaction>> call(GetHistoryParams params) =>
      _transactionRepository.getClientTransactions(
        clientId: params.clientId,
        limit: params.limit,
        lastTransaction: params.lastTransaction,
      );
}
