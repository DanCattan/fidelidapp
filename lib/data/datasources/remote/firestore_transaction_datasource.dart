// lib/data/datasources/remote/firestore_transaction_datasource.dart
// ─────────────────────────────────────────────────────────────────────────────
// Raw Firestore READS for the `transactions/` collection.
//
// WHY read-only: Transactions are only WRITTEN by Cloud Functions
// (processTransaction) to prevent client-side point manipulation.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/data/models/transaction_dto.dart';
import 'package:injectable/injectable.dart';

/// Wraps Firestore READ operations for the `transactions/` collection.
@injectable
final class FirestoreTransactionDatasource {
  /// Creates [FirestoreTransactionDatasource].
  const FirestoreTransactionDatasource(this._firestore);

  final FirebaseFirestore _firestore;

  static const _col = 'transactions';

  /// Returns the last [limit] transactions for [clientId], newest first.
  Future<List<TransactionDto>> getTransactionsByClient(
    String clientId, {
    int limit = 50,
  }) async {
    final snapshot = await _firestore
        .collection(_col)
        .where('client_id', isEqualTo: clientId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => TransactionDto.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }

  /// Returns the last [limit] transactions for a [commerceId], newest first.
  Future<List<TransactionDto>> getTransactionsByCommerce(
    String commerceId, {
    int limit = 100,
  }) async {
    final snapshot = await _firestore
        .collection(_col)
        .where('commerce_id', isEqualTo: commerceId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => TransactionDto.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  }
}
