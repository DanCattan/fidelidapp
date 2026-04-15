// lib/domain/entities/subscription_status.dart
/// Represents the subscription lifecycle state of a Commerce.
enum SubscriptionStatus {
  /// Subscription is active and paid.
  active,

  /// Trial period — may have limited features.
  trial,

  /// Payment failed or subscription lapsed.
  expired,

  /// Awaiting payment confirmation.
  pending,

  /// Manually suspended by admin.
  suspended;

  /// Parses from Firestore string value.
  static SubscriptionStatus fromString(String value) => switch (value) {
        'active' => SubscriptionStatus.active,
        'trial' => SubscriptionStatus.trial,
        'expired' => SubscriptionStatus.expired,
        'pending' => SubscriptionStatus.pending,
        'suspended' => SubscriptionStatus.suspended,
        _ => throw ArgumentError('Unknown SubscriptionStatus: $value'),
      };

  /// Serializes to Firestore string.
  String get value => name;
}
