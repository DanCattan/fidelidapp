// lib/data/models/transaction_dto.dart
// ─────────────────────────────────────────────────────────────────────────────
// DTO for [LoyaltyTransaction]. Serializes to/from Firestore `transactions/`.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/loyalty_transaction.dart';
import 'package:fidelidapp/domain/entities/transaction_type.dart';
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

  final String timestamp;

  @JsonKey(name: 'reward_id')
  final String? rewardId;

  final String? description;

  Map<String, dynamic> toJson() => _$TransactionDtoToJson(this);

  /// Maps to [LoyaltyTransaction] domain entity.
  LoyaltyTransaction toEntity() => LoyaltyTransaction(
    id: id,
    clientId: clientId,
    programId: programId,
    commerceId: commerceId,
    type: TransactionType.fromString(type),
    points: points,
    timestamp: DateTime.parse(timestamp),
    rewardId: rewardId,
    description: description ?? '',
  );
}
