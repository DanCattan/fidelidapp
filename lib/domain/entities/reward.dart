// lib/domain/entities/reward.dart
/// A redeemable reward within a [LoyaltyProgram].
class Reward {
  /// Creates a [Reward].
  const Reward({
    required this.id,
    required this.programId,
    required this.name,
    required this.description,
    required this.pointsCost,
    required this.stock,
    required this.isActive,
    this.imageUrl,
  });

  /// Firestore document ID.
  final String id;

  /// Owning loyalty program ID.
  final String programId;

  /// Display name (e.g. "Free Coffee").
  final String name;

  /// Description shown to the client.
  final String description;

  /// Points required to redeem this reward.
  final int pointsCost;

  /// Available stock. -1 means unlimited.
  final int stock;

  /// Whether this reward is currently available for redemption.
  final bool isActive;

  /// Optional reward image URL.
  final String? imageUrl;

  /// Returns true only if there is stock available (or unlimited).
  bool get isAvailable => isActive && (stock == -1 || stock > 0);

  Reward copyWith({
    String? id,
    String? programId,
    String? name,
    String? description,
    int? pointsCost,
    int? stock,
    bool? isActive,
    String? imageUrl,
  }) {
    return Reward(
      id: id ?? this.id,
      programId: programId ?? this.programId,
      name: name ?? this.name,
      description: description ?? this.description,
      pointsCost: pointsCost ?? this.pointsCost,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Reward && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
