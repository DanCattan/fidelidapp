// lib/domain/entities/commerce_progress.dart
// ─────────────────────────────────────────────────────────────────────────────
// Entity linking a Client to a Commerce with their specific gamification data.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/commerce_tier.dart';

/// Represents a user's progress and stats within a specific Commerce.
class CommerceProgress {
  /// Creates a [CommerceProgress].
  const CommerceProgress({
    required this.clientId,
    required this.commerceId,
    this.totalExp = 0,
    this.currentTier = CommerceTier.bronze,
    this.currentStamps = 0,
    this.redemptionsCount = 0,
    this.hasLiked = false,
    this.currentStreak = 0,
    this.lastTransactionDate,
    this.receivedGiftsIds = const [],
  });

  /// The ID of the client user.
  final String clientId;

  /// The ID of the commerce.
  final String commerceId;

  /// Total Experience Points accumulated by the user in this commerce.
  final int totalExp;

  /// The current ranking tier of the user.
  final CommerceTier currentTier;

  /// The unspent stamps the user currently holds for this commerce.
  final int currentStamps;

  /// Total number of times the user has claimed a reward here.
  final int redemptionsCount;

  /// Whether the user has liked this commerce.
  final bool hasLiked;

  /// The user's current consecutive visitation streak (measured in < 7 days gaps).
  final int currentStreak;

  /// The timestamp of the user's last received stamp/reward.
  final DateTime? lastTransactionDate;

  /// List of IDs of surprise gifts already received by the user in this commerce.
  final List<String> receivedGiftsIds;

  // ── Business Rules ─────────────────────────────────────────────────────────

  /// Computes the correct [CommerceTier] given an EXP amount.
  static CommerceTier calculateTierForExp(int exp) {
    if (exp >= 300) return CommerceTier.diamond;
    if (exp >= 150) return CommerceTier.gold;
    if (exp >= 50) return CommerceTier.silver;
    return CommerceTier.bronze;
  }

  /// Adds EXP and automatically recalculates the Rank Tier.
  CommerceProgress addExp(int expAmount) {
    final newExp = totalExp + expAmount;
    final newTier = calculateTierForExp(newExp);
    return copyWith(totalExp: newExp, currentTier: newTier);
  }

  /// Creates a copy of this [CommerceProgress] with updated values.
  CommerceProgress copyWith({
    String? clientId,
    String? commerceId,
    int? totalExp,
    CommerceTier? currentTier,
    int? currentStamps,
    int? redemptionsCount,
    bool? hasLiked,
    int? currentStreak,
    DateTime? lastTransactionDate,
    List<String>? receivedGiftsIds,
  }) {
    return CommerceProgress(
      clientId: clientId ?? this.clientId,
      commerceId: commerceId ?? this.commerceId,
      totalExp: totalExp ?? this.totalExp,
      currentTier: currentTier ?? this.currentTier,
      currentStamps: currentStamps ?? this.currentStamps,
      redemptionsCount: redemptionsCount ?? this.redemptionsCount,
      hasLiked: hasLiked ?? this.hasLiked,
      currentStreak: currentStreak ?? this.currentStreak,
      lastTransactionDate: lastTransactionDate ?? this.lastTransactionDate,
      receivedGiftsIds: receivedGiftsIds ?? this.receivedGiftsIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CommerceProgress &&
          runtimeType == other.runtimeType &&
          clientId == other.clientId &&
          commerceId == other.commerceId &&
          totalExp == other.totalExp &&
          currentTier == other.currentTier &&
          currentStamps == other.currentStamps &&
          redemptionsCount == other.redemptionsCount &&
          hasLiked == other.hasLiked &&
          currentStreak == other.currentStreak &&
          lastTransactionDate == other.lastTransactionDate &&
          receivedGiftsIds == other.receivedGiftsIds;

  @override
  int get hashCode => 
      clientId.hashCode ^ 
      commerceId.hashCode ^
      totalExp.hashCode ^
      currentTier.hashCode ^
      currentStamps.hashCode ^
      redemptionsCount.hashCode ^
      hasLiked.hashCode ^
      currentStreak.hashCode ^
      lastTransactionDate.hashCode ^
      receivedGiftsIds.hashCode;

  @override
  String toString() =>
      'CommerceProgress(clientId: $clientId, commerceId: $commerceId, '
      'tier: ${currentTier.name}, exp: $totalExp, gifts: ${receivedGiftsIds.length})';
}
