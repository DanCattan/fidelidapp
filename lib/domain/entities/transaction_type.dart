// lib/domain/entities/transaction_type.dart
/// Whether a loyalty transaction is an earn, redeem, or surprise gift action.
enum TransactionType {
  /// Client earned points from a purchase.
  earn,

  /// Client redeemed points for a reward.
  redeem,

  /// Client received a surprise gift from the commerce.
  /// Does NOT alter point balance. Shown in history as a delight event.
  surprise,

  /// Client donated points to a cause.
  donation;

  /// Parses from Firestore string. Falls back to [earn] for unknown values.
  static TransactionType fromString(String value) => switch (value) {
        'earn'     => TransactionType.earn,
        'redeem'   => TransactionType.redeem,
        'surprise' => TransactionType.surprise,
        'donation' => TransactionType.donation,
        _          => TransactionType.earn,
      };

  /// Serializes to Firestore string.
  String get value => name;

  bool get isScoring => this == earn || this == redeem;
}
