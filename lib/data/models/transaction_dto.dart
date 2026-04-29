// lib/data/models/transaction_dto.dart
// ─────────────────────────────────────────────────────────────────────────────
// DTO for [LoyaltyTransaction]. Serializes to/from Firestore `transactions/`.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as cf;
import 'package:json_annotation/json_annotation.dart';

part 'transaction_dto.g.dart';

/// Firestore DTO for a document in the `transactions/` collection.
@JsonSerializable()
class TransactionDto {

  factory TransactionDto.fromJson(Map<String, dynamic> json) =>
      _$TransactionDtoFromJson(json);
  /// Creates a [TransactionDto].
  const TransactionDto({
    required this.id,
    required this.clientId,
    required this.programId,
    required this.commerceId,
    required this.type,
    required this.points,
    required this.timestamp,
    this.rewardId,
    this.description,
  });

  final String id;

  @JsonKey(name: 'client_id')
  final String clientId;

  @JsonKey(name: 'program_id')
  final String programId;

  @JsonKey(name: 'commerce_id')
  final String commerceId;

  /// 'earn' | 'redeem'
  final String type;

  final int points;

  @JsonKey(name: 'created_at')
  final dynamic timestamp;

  @JsonKey(name: 'reward_id')
  final String? rewardId;

  final String? description;

  Map<String, dynamic> toJson() => _$TransactionDtoToJson(this);

  /// Maps to [LoyaltyTransaction] domain entity.
  LoyaltyTransaction toEntity() {
    DateTime parsedDate;
    if (timestamp is cf.Timestamp) {
      parsedDate = (timestamp as cf.Timestamp).toDate();
    } else if (timestamp is String) {
      parsedDate = DateTime.tryParse(timestamp as String) ?? DateTime.now();
    } else if (timestamp is DateTime) {
      parsedDate = timestamp as DateTime;
    } else {
      parsedDate = DateTime.now();
    }

    return LoyaltyTransaction(
      id: id,
      clientId: clientId,
      programId: programId,
      commerceId: commerceId,
      type: TransactionType.fromString(type),
      points: points,
      timestamp: parsedDate,
      rewardId: rewardId,
      description: description ?? '',
    );
  }
}
