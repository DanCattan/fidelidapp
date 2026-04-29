// lib/data/models/commerce_progress_dto.dart
// ─────────────────────────────────────────────────────────────────────────────
// DTO for [CommerceProgress]. Serializes to/from Firestore.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fidelidapp/domain/entities/commerce_tier.dart';
import 'package:json_annotation/json_annotation.dart';

part 'commerce_progress_dto.g.dart';

@JsonSerializable()
class CommerceProgressDto {
  /// Creates a [CommerceProgressDto].
  const CommerceProgressDto({
    this.clientId,
    this.commerceId,
    this.totalExp,
    this.currentTier,
    this.currentStamps,
    this.redemptionsCount,
    this.hasLiked,
    this.currentStreak,
    this.lastTransactionDate,
    this.receivedGiftsIds,
  });

  factory CommerceProgressDto.fromJson(Map<String, dynamic> json) =>
      _$CommerceProgressDtoFromJson(json);

  /// Creates a [CommerceProgressDto] from a [CommerceProgress] domain entity.
  factory CommerceProgressDto.fromEntity(CommerceProgress entity) =>
      CommerceProgressDto(
        clientId: entity.clientId,
        commerceId: entity.commerceId,
        totalExp: entity.totalExp,
        currentTier: entity.currentTier.value,
        currentStamps: entity.currentStamps,
        redemptionsCount: entity.redemptionsCount,
        hasLiked: entity.hasLiked,
        currentStreak: entity.currentStreak,
        lastTransactionDate: entity.lastTransactionDate?.toIso8601String(),
        receivedGiftsIds: entity.receivedGiftsIds,
      );

  @JsonKey(name: 'client_id')
  final String? clientId;

  @JsonKey(name: 'commerce_id')
  final String? commerceId;

  @JsonKey(name: 'total_exp')
  final int? totalExp;

  @JsonKey(name: 'current_tier')
  final String? currentTier;

  @JsonKey(name: 'current_stamps')
  final int? currentStamps;

  @JsonKey(name: 'redemptions_count')
  final int? redemptionsCount;

  @JsonKey(name: 'has_liked')
  final bool? hasLiked;

  @JsonKey(name: 'current_streak')
  final int? currentStreak;

  @JsonKey(name: 'last_transaction_date')
  final String? lastTransactionDate;

  @JsonKey(name: 'received_gifts_ids')
  final List<String>? receivedGiftsIds;

  Map<String, dynamic> toJson() => _$CommerceProgressDtoToJson(this);

  /// Converts this DTO into a domain [CommerceProgress].
  CommerceProgress toEntity() {
    final expValue = totalExp ?? 0;
    return CommerceProgress(
      clientId: clientId ?? '',
      commerceId: commerceId ?? '',
      totalExp: expValue,
      currentTier: CommerceTier.fromExp(expValue),
      currentStamps: currentStamps ?? 0,
      redemptionsCount: redemptionsCount ?? 0,
      hasLiked: hasLiked ?? false,
      currentStreak: currentStreak ?? 0,
      lastTransactionDate: lastTransactionDate != null ? DateTime.tryParse(lastTransactionDate!) : null,
      receivedGiftsIds: receivedGiftsIds ?? [],
    );
  }
}
