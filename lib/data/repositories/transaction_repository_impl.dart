// lib/data/repositories/transaction_repository_impl.dart
// ─────────────────────────────────────────────────────────────────────────────
// Firestore-backed implementation of [ITransactionRepository].
// Provides READ access to the /transactions collection.
// Writes are exclusively handled by Cloud Functions (processTransaction).
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/core/errors/failures.dart';
import 'package:fidelidapp/core/logging/app_logger.dart';
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:fidelidapp/domain/repositories/i_transaction_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';

/// Firestore implementation of [ITransactionRepository].
@LazySingleton(as: ITransactionRepository)
final class TransactionRepositoryImpl implements ITransactionRepository {
  /// Creates [TransactionRepositoryImpl].
  const TransactionRepositoryImpl(this._firestore);

  final FirebaseFirestore _firestore;

  static const String _tag = 'TransactionRepo';
  static const String _collection = 'transactions';

  @override
  TaskEither<Failure, List<LoyaltyTransaction>> getClientTransactions({
    required String clientId,
    int limit = 20,
    LoyaltyTransaction? lastTransaction,
  }) => TaskEither(() async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(_collection)
          .where('client_id', isEqualTo: clientId)
          .orderBy('created_at', descending: true)
          .limit(limit);

      if (lastTransaction != null) {
        final lastDoc = await _firestore
            .collection(_collection)
            .doc(lastTransaction.id)
            .get(const GetOptions(source: Source.serverAndCache));
        if (lastDoc.exists) {
          query = query.startAfterDocument(lastDoc);
        }
      }

      final snapshot = await query.get(
        const GetOptions(source: Source.serverAndCache),
      );
      return right(snapshot.docs.map(_mapDoc).toList());
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'getClientTransactions failed', e, st);
      return left(const DatabaseFailure());
    }
  });

  @override
  TaskEither<Failure, List<LoyaltyTransaction>> getCommerceTransactions({
    required String commerceId,
    int limit = 50,
    LoyaltyTransaction? lastTransaction,
  }) => TaskEither(() async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(_collection)
          .where('commerce_id', isEqualTo: commerceId)
          .orderBy('created_at', descending: true)
          .limit(limit);

      if (lastTransaction != null) {
        final lastDoc = await _firestore
            .collection(_collection)
            .doc(lastTransaction.id)
            .get(const GetOptions(source: Source.serverAndCache));
        if (lastDoc.exists) {
          query = query.startAfterDocument(lastDoc);
        }
      }

      final snapshot = await query.get(
        const GetOptions(source: Source.serverAndCache),
      );
      return right(snapshot.docs.map(_mapDoc).toList());
    } on Exception catch (e, st) {
      AppLogger.e(_tag, 'getCommerceTransactions failed', e, st);
      return left(const DatabaseFailure());
    }
  });

  LoyaltyTransaction _mapDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return LoyaltyTransaction(
      id: doc.id,
      clientId: data['client_id'] as String,
      commerceId: data['commerce_id'] as String,
      programId: data['program_id'] as String? ?? '',
      type: TransactionType.fromString(data['type'] as String? ?? 'earn'),
      points: (data['points'] as num).toInt(),
      description: data['description'] as String? ?? '',
      timestamp: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      rewardId: data['reward_id'] as String?,
    );
  }
}
