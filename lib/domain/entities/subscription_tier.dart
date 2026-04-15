// lib/domain/entities/subscription_tier.dart
/// Represents the level of access a Commerce has.
enum SubscriptionTier {
  /// Basic access, typically limited features.
  free,

  /// Initial full-access period.
  trial,

  /// Full access to all premium features.
  pro;

  /// Parses from Firestore string value.
  static SubscriptionTier fromString(String value) => switch (value) {
        'free' => SubscriptionTier.free,
        'trial' => SubscriptionTier.trial,
        'pro' => SubscriptionTier.pro,
        _ => throw ArgumentError('Unknown SubscriptionTier: $value'),
      };

  /// Serializes to Firestore string.
  String get value => name;
}
