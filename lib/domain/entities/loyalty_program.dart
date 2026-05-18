// lib/domain/entities/loyalty_program.dart
import 'package:fidelidapp/domain/entities/card_customization.dart';
import 'package:fidelidapp/domain/entities/reward.dart';

/// A loyalty program created by a [Commerce] for their customers.
class LoyaltyProgram {
  /// Creates a [LoyaltyProgram].
  const LoyaltyProgram({
    required this.id,
    required this.commerceId,
    required this.name,
    required this.description,
    required this.pointsPerUnit,
    required this.rewards,
    required this.isActive,
    required this.createdAt,
    this.logoUrl,
    this.stampAmount = 10,
    this.stampIcon,
    this.brandColor,
    this.customization,
  });

  /// Firestore document ID.
  final String id;

  /// The owning commerce ID.
  final String commerceId;

  /// Program display name (e.g. "Coffee Club").
  final String name;

  /// Short description shown to clients.
  final String description;

  /// Points awarded per 1 unit of currency spent (e.g. 1 point per $1).
  final int pointsPerUnit;

  /// Available [Reward]s within this program.
  final List<Reward> rewards;

  /// Whether the program is currently accepting new transactions.
  final bool isActive;

  /// Creation timestamp.
  final DateTime createdAt;

  /// Optional program logo URL.
  final String? logoUrl;

  /// Amount of stamps required to get a reward.
  final int stampAmount;

  /// String identifier for the icon to represent the stamp.
  final String? stampIcon;

  /// Hex string representation for the brand color.
  final String? brandColor;

  /// Advanced visual configuration for the loyalty card.
  final CardCustomization? customization;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoyaltyProgram &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  /// Creates a copy of this [LoyaltyProgram] with the given fields replaced with new values.
  LoyaltyProgram copyWith({
    String? id,
    String? commerceId,
    String? name,
    String? description,
    int? pointsPerUnit,
    List<Reward>? rewards,
    bool? isActive,
    DateTime? createdAt,
    String? logoUrl,
    int? stampAmount,
    String? stampIcon,
    String? brandColor,
    CardCustomization? customization,
  }) {
    return LoyaltyProgram(
      id: id ?? this.id,
      commerceId: commerceId ?? this.commerceId,
      name: name ?? this.name,
      description: description ?? this.description,
      pointsPerUnit: pointsPerUnit ?? this.pointsPerUnit,
      rewards: rewards ?? this.rewards,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      logoUrl: logoUrl ?? this.logoUrl,
      stampAmount: stampAmount ?? this.stampAmount,
      stampIcon: stampIcon ?? this.stampIcon,
      brandColor: brandColor ?? this.brandColor,
      customization: customization ?? this.customization,
    );
  }
}
