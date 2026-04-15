import 'package:collection/collection.dart';
import 'package:fidelidapp/domain/entities/surprise_gift.dart';

// lib/domain/entities/gamification_settings.dart
// ─────────────────────────────────────────────────────────────────────────────
// Business rules defined by the Commerce Owner for EXP distribution and gifts.
// ─────────────────────────────────────────────────────────────────────────────

/// Represents the amount of Experience (EXP) a Commerce explicitly grants
/// to its clients for completing certain loyalty actions.
class GamificationSettings {
  const GamificationSettings({
    this.rewardPerStamp = 50,
    this.rewardPerPrize = 200,
    this.tierBenefits = const {},
    this.surpriseGifts = const [],
    this.programDocumentId,
  });

  /// The amount of EXP granted to a client every time they get a new stamp.
  final int rewardPerStamp;

  /// The amount of EXP granted to a client when they successfully fill
  /// their stamp card and claim the prize.
  final int rewardPerPrize;

  /// Customizable benefit descriptions for each tier.
  final Map<String, String> tierBenefits;

  /// Merchant-configured surprise gift rules.
  final List<SurpriseGift> surpriseGifts;

  /// The Firestore document ID of the loyalty program that owns these settings.
  /// Used for direct, zero-query updates.
  final String? programDocumentId;

  /// Returns only the gifts that are currently active and enabled.
  List<SurpriseGift> get activeGifts =>
      surpriseGifts.where((g) => g.isCurrentlyActive).toList();

  GamificationSettings copyWith({
    int? rewardPerStamp,
    int? rewardPerPrize,
    Map<String, String>? tierBenefits,
    List<SurpriseGift>? surpriseGifts,
    String? programDocumentId,
  }) {
    return GamificationSettings(
      rewardPerStamp: rewardPerStamp ?? this.rewardPerStamp,
      rewardPerPrize: rewardPerPrize ?? this.rewardPerPrize,
      tierBenefits: tierBenefits ?? this.tierBenefits,
      surpriseGifts: surpriseGifts ?? this.surpriseGifts,
      programDocumentId: programDocumentId ?? this.programDocumentId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GamificationSettings &&
          runtimeType == other.runtimeType &&
          rewardPerStamp == other.rewardPerStamp &&
          rewardPerPrize == other.rewardPerPrize &&
          programDocumentId == other.programDocumentId &&
          const MapEquality().equals(tierBenefits, other.tierBenefits) &&
          const ListEquality().equals(surpriseGifts, other.surpriseGifts);

  @override
  int get hashCode =>
      rewardPerStamp.hashCode ^
      rewardPerPrize.hashCode ^
      tierBenefits.hashCode ^
      surpriseGifts.hashCode ^
      programDocumentId.hashCode;

  @override
  String toString() =>
      'GamificationSettings(stamp: $rewardPerStamp, prize: $rewardPerPrize, '
      'gifts: ${surpriseGifts.length})';
}
