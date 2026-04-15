// lib/domain/entities/loyalty_transaction.dart
import 'package:fidelidapp/domain/entities/transaction_type.dart';

/// A recorded point earn or redemption event.
///
/// WHY: Transactions are immutable records (append-only in Firestore).
/// They are ONLY written by Cloud Functions — never by the client. This
/// prevents point manipulation by modifying or faking transaction documents.
class LoyaltyTransaction {
  /// Creates a [LoyaltyTransaction].
  const LoyaltyTransaction({
    required this.id,
    required this.clientId,
    required this.commerceId,
    required this.programId,
    required this.type,
    required this.points,
    required this.description,
    required this.timestamp,
    this.rewardId,
  });

  /// Firestore document ID.
  final String id;

  /// The client who earned or redeemed points.
  final String clientId;

  /// The commerce associated with this transaction.
  final String commerceId;

  /// The loyalty program this transaction belongs to.
  final String programId;

  /// Whether this is an earn or redeem transaction.
  final TransactionType type;

  /// Point delta (positive = earned, negative = redeemed).
  final int points;

  /// Human-readable description (e.g. "Purchase at Coffee Club - $12.00").
  final String description;

  /// UTC timestamp of the transaction.
  final DateTime timestamp;

  /// If [type] is [TransactionType.redeem], the redeemed reward's ID.
  final String? rewardId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoyaltyTransaction &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
