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
    required this.clientId,
    required this.commerceId,
    required this.totalExp,
    required this.currentTier,
    required this.currentStamps,
    required this.redemptionsCount,
    required this.hasLiked,
    required this.currentStreak,
    this.lastTransactionDate,
  });

  factory CommerceProgressDto.fromJson(Map<String, dynamic> json) =>
      _$CommerceProgressDtoFromJson(json);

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
      );

  @JsonKey(name: 'client_id')
  final String clientId;

  @JsonKey(name: 'commerce_id')
  final String commerceId;

  @JsonKey(name: 'total_exp', defaultValue: 0)
  final int totalExp;

  @JsonKey(name: 'current_tier', defaultValue: 'bronze')
  final String currentTier;

  @JsonKey(name: 'current_stamps', defaultValue: 0)
  final int currentStamps;

  @JsonKey(name: 'redemptions_count', defaultValue: 0)
  final int redemptionsCount;

  @JsonKey(name: 'has_liked', defaultValue: false)
  final bool hasLiked;

  @JsonKey(name: 'current_streak', defaultValue: 0)
  final int currentStreak;

  @JsonKey(name: 'last_transaction_date')
  final String? lastTransactionDate;

  Map<String, dynamic> toJson() => _$CommerceProgressDtoToJson(this);

  /// Converts this DTO into a domain [CommerceProgress].
  /// NOTE: We derive the tier from [totalExp] instead of relying solely on
  /// the stored [currentTier] string. This ensures the UI is always consistent
  /// even if values are edited manually in the Firestore Emulator for testing.
  CommerceProgress toEntity() => CommerceProgress(
    clientId: clientId,
    commerceId: commerceId,
    totalExp: totalExp,
    currentTier: CommerceTier.fromExp(totalExp),
    currentStamps: currentStamps,
    redemptionsCount: redemptionsCount,
    hasLiked: hasLiked,
    currentStreak: currentStreak,
    lastTransactionDate: lastTransactionDate != null ? DateTime.tryParse(lastTransactionDate!) : null,
  );
}
