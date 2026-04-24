// lib/domain/entities/subscription_tier.dart
/// Represents the level of access a Commerce has.
enum SubscriptionTier {
  /// Basic access.
  lite,

  /// Full access to all premium features.
  pro,

  /// @deprecated Initial full-access period. Use [pro] for new accounts needing full access.
  trial;

  /// Parses from Firestore string value.
  static SubscriptionTier fromString(String value) => switch (value) {
        'lite' || 'free' => SubscriptionTier.lite,
        'pro' => SubscriptionTier.pro,
        'trial' => SubscriptionTier.trial,
        _ => SubscriptionTier.lite,
      };

  /// Serializes to Firestore string.
  String get value => name;
}
