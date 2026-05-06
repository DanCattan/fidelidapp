// lib/domain/entities/commerce.dart
// ─────────────────────────────────────────────────────────────────────────────
// Commerce entity — represents a business subscribed to FidelidApp.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/commerce_progress.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart';

/// A registered commerce (business) in the loyalty platform.
class Commerce {
  /// Creates a [Commerce].
  const Commerce({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.subscriptionStatus,
    required this.subscriptionTier,
    required this.subscriptionExpiry,
    required this.createdAt,
    this.logoUrl,
    this.description,
    this.shortDescription,
    this.city,
    this.address,
    this.latitude,
    this.longitude,
    this.rating,
    this.bannerUrl,
    this.openTime,
    this.closeTime,
    this.acceptsDonations = false,
    this.hasPointsSystem = false,
    this.likesCount = 0,
    this.totalCustomers = 0,
    this.totalRedemptions = 0,
    this.userProgress,
    this.gamificationSettings = const GamificationSettings(),
    this.cooldownMinutes = 0,
    this.streakTimeoutDays = 3,
    this.tierTimeoutDays = 30,
    this.geofenceRadius = 200,
    this.geofenceActive = false,
    this.openingHours,
    this.menuUrl,
    this.phone,
    this.brandColor,
    this.instagramUrl,
    this.websiteUrl,
    this.lastLoyaltyUpdate,
  });

  /// Firestore document ID for this commerce.
  final String id;

  /// UID of the [AppUser] who owns this commerce.
  final String ownerId;

  /// Display name of the commerce.
  final String name;

  /// Business category (e.g. "Restaurant", "Retail").
  final String category;

  /// Current subscription state.
  final SubscriptionStatus subscriptionStatus;

  /// The level of access (lite, pro).
  final SubscriptionTier subscriptionTier;

  /// UTC timestamp when the subscription expires. For 'lite', it may be far in the future or ignored during testing.
  final DateTime subscriptionExpiry;

  /// Commerce creation timestamp.
  final DateTime createdAt;

  /// Optional logo URL.
  final String? logoUrl;

  /// Optional commerce description.
  final String? description;

  /// Optional short description for cards.
  final String? shortDescription;

  /// City where the commerce is located.
  final String? city;

  /// Full address of the commerce.
  final String? address;

  /// Geo latitude.
  final double? latitude;

  /// Geo longitude.
  final double? longitude;

  /// Average user rating (0.0 to 5.0).
  final double? rating;

  /// Optional high-quality banner image for the Home screen.
  final String? bannerUrl;

  /// Optional opening time string (e.g. '09:00 AM')
  final String? openTime;

  /// Optional closing time string (e.g. '10:00 PM')
  final String? closeTime;

  /// Whether the commerce accepts donations.
  final bool acceptsDonations;

  /// Whether the commerce has an active points/stamps system.
  final bool hasPointsSystem;

  /// Global count of "Likes" received from verified users.
  final int likesCount;

  /// Global count of unique customers (users with at least 1 stamp here).
  final int totalCustomers;

  /// Global count of redeemed rewards in this commerce.
  final int totalRedemptions;

  /// Optional injected user progress specific to this commerce.
  final CommerceProgress? userProgress;

  /// The custom rules (EXP points) set by the owner for their gamification loop.
  final GamificationSettings gamificationSettings;

  /// Waiting time (in minutes) required between stamps for the same client.
  final int cooldownMinutes;

  /// Maximum days between visits before resetting the streak.
  final int streakTimeoutDays;

  /// Maximum days between visits before suspending tier benefits.
  final int tierTimeoutDays;

  /// Radius in meters to trigger proximity alerts.
  final int geofenceRadius;

  /// Whether proximity alerts are enabled for this commerce.
  final bool geofenceActive;

  /// Optional opening hours string/description.
  final String? openingHours;

  /// Optional URL to the digital menu (PDF).
  final String? menuUrl;

  /// Optional contact phone number.
  final String? phone;

  /// Optional brand color as a hex string (e.g. '#FF5733').
  final String? brandColor;

  /// Optional Instagram handle or URL.
  final String? instagramUrl;

  /// Optional website URL.
  final String? websiteUrl;

  /// Timestamp of the last time the loyalty parameters (stamps, EXP) were changed.
  final DateTime? lastLoyaltyUpdate;

  /// Returns true if the commerce has enough info to display a complete profile.
  bool get isComplete =>
      logoUrl != null &&
      (address != null || city != null) &&
      (openingHours != null || (openTime != null && closeTime != null)) &&
      description != null &&
      description!.isNotEmpty;

  /// Creates a copy of this [Commerce] with updated values.
  Commerce copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? category,
    SubscriptionStatus? subscriptionStatus,
    SubscriptionTier? subscriptionTier,
    DateTime? subscriptionExpiry,
    DateTime? createdAt,
    String? logoUrl,
    String? description,
    String? shortDescription,
    String? city,
    String? address,
    double? latitude,
    double? longitude,
    double? rating,
    String? bannerUrl,
    String? openTime,
    String? closeTime,
    bool? acceptsDonations,
    bool? hasPointsSystem,
    int? likesCount,
    int? totalCustomers,
    int? totalRedemptions,
    CommerceProgress? userProgress,
    GamificationSettings? gamificationSettings,
    int? cooldownMinutes,
    int? streakTimeoutDays,
    int? tierTimeoutDays,
    int? geofenceRadius,
    bool? geofenceActive,
    String? openingHours,
    String? menuUrl,
    String? phone,
    String? brandColor,
    String? instagramUrl,
    String? websiteUrl,
    DateTime? lastLoyaltyUpdate,
  }) {
    return Commerce(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      category: category ?? this.category,
      subscriptionStatus: subscriptionStatus ?? this.subscriptionStatus,
      subscriptionTier: subscriptionTier ?? this.subscriptionTier,
      subscriptionExpiry: subscriptionExpiry ?? this.subscriptionExpiry,
      createdAt: createdAt ?? this.createdAt,
      logoUrl: logoUrl ?? this.logoUrl,
      description: description ?? this.description,
      shortDescription: shortDescription ?? this.shortDescription,
      city: city ?? this.city,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rating: rating ?? this.rating,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      openTime: openTime ?? this.openTime,
      closeTime: closeTime ?? this.closeTime,
      acceptsDonations: acceptsDonations ?? this.acceptsDonations,
      hasPointsSystem: hasPointsSystem ?? this.hasPointsSystem,
      likesCount: likesCount ?? this.likesCount,
      totalCustomers: totalCustomers ?? this.totalCustomers,
      totalRedemptions: totalRedemptions ?? this.totalRedemptions,
      userProgress: userProgress ?? this.userProgress,
      gamificationSettings: gamificationSettings ?? this.gamificationSettings,
      cooldownMinutes: cooldownMinutes ?? this.cooldownMinutes,
      streakTimeoutDays: streakTimeoutDays ?? this.streakTimeoutDays,
      tierTimeoutDays: tierTimeoutDays ?? this.tierTimeoutDays,
      geofenceRadius: geofenceRadius ?? this.geofenceRadius,
      geofenceActive: geofenceActive ?? this.geofenceActive,
      openingHours: openingHours ?? this.openingHours,
      menuUrl: menuUrl ?? this.menuUrl,
      phone: phone ?? this.phone,
      brandColor: brandColor ?? this.brandColor,
      instagramUrl: instagramUrl ?? this.instagramUrl,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      lastLoyaltyUpdate: lastLoyaltyUpdate ?? this.lastLoyaltyUpdate,
    );
  }

  // ── Business Rules ─────────────────────────────────────────────────────────

  /// Returns true only if the subscription is [SubscriptionStatus.active]
  /// AND the expiry is in the future.
  ///
  /// WHY: We check both status AND date so that a race condition between the
  /// Cloud Function update and the client read doesn't falsely grant access.
  bool get hasActiveSubscription =>
      (subscriptionStatus == SubscriptionStatus.active || 
       subscriptionStatus == SubscriptionStatus.trial) &&
      subscriptionExpiry.isAfter(DateTime.now().toUtc());

  /// Returns true if the commerce has access to Premium features.
  /// This requires an active Pro subscription.
  bool get hasPremiumAccess =>
      hasActiveSubscription &&
      (subscriptionTier == SubscriptionTier.pro ||
          subscriptionTier == SubscriptionTier.trial);

  /// Returns true if the subscription expires within the next 7 days.
  bool get isSubscriptionExpiringSoon =>
      hasActiveSubscription &&
      subscriptionExpiry.difference(DateTime.now().toUtc()).inDays <= 7;

  // ── Loyalty Restrictions ───────────────────────────────────────────────────

  /// Possible stamp amounts based on subscription.
  /// Basic: {5, 10, 15}
  /// Pro/Trial: 1 to 30
  List<int> get allowedStampAmounts {
    if (hasPremiumAccess) {
      return List<int>.generate(30, (i) => i + 1);
    }
    return [5, 10, 15];
  }

  /// Whether EXP settings are locked (Basic plan).
  bool get isExpCustomizationLocked => !hasPremiumAccess;

  /// Returns the seconds remaining until the next allowed modification.
  /// Basic: 30 days cooldown.
  /// Pro: 24h cooldown.
  int get loyaltyUpdateCooldownRemaining {
    if (lastLoyaltyUpdate == null) return 0;
    
    final cooldownDays = hasPremiumAccess ? 1 : 30;
    final nextUpdate = lastLoyaltyUpdate!.add(Duration(days: cooldownDays));
    final diff = nextUpdate.difference(DateTime.now());
    
    return diff.isNegative ? 0 : diff.inSeconds;
  }

  /// Whether the commerce can currently update their loyalty settings.
  bool get canModifyLoyaltySettings => loyaltyUpdateCooldownRemaining == 0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Commerce &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          ownerId == other.ownerId &&
          name == other.name &&
          category == other.category &&
          subscriptionStatus == other.subscriptionStatus &&
          subscriptionTier == other.subscriptionTier &&
          logoUrl == other.logoUrl &&
          description == other.description &&
          city == other.city &&
          address == other.address &&
          bannerUrl == other.bannerUrl &&
          openTime == other.openTime &&
          closeTime == other.closeTime &&
          acceptsDonations == other.acceptsDonations &&
          hasPointsSystem == other.hasPointsSystem &&
          likesCount == other.likesCount &&
          totalCustomers == other.totalCustomers &&
          totalRedemptions == other.totalRedemptions &&
          userProgress == other.userProgress &&
          cooldownMinutes == other.cooldownMinutes &&
          streakTimeoutDays == other.streakTimeoutDays &&
          tierTimeoutDays == other.tierTimeoutDays &&
          openingHours == other.openingHours &&
          menuUrl == other.menuUrl &&
          phone == other.phone &&
          brandColor == other.brandColor &&
          instagramUrl == other.instagramUrl &&
          websiteUrl == other.websiteUrl &&
          gamificationSettings == other.gamificationSettings;

  @override
  int get hashCode =>
      id.hashCode ^
      ownerId.hashCode ^
      name.hashCode ^
      category.hashCode ^
      subscriptionStatus.hashCode ^
      subscriptionTier.hashCode ^
      (logoUrl?.hashCode ?? 0) ^
      (description?.hashCode ?? 0) ^
      (city?.hashCode ?? 0) ^
      (address?.hashCode ?? 0) ^
      (bannerUrl?.hashCode ?? 0) ^
      (openTime?.hashCode ?? 0) ^
      (closeTime?.hashCode ?? 0) ^
      acceptsDonations.hashCode ^
      hasPointsSystem.hashCode ^
      likesCount.hashCode ^
      totalCustomers.hashCode ^
      totalRedemptions.hashCode ^
      userProgress.hashCode ^
      cooldownMinutes.hashCode ^
      streakTimeoutDays.hashCode ^
      tierTimeoutDays.hashCode ^
      (openingHours?.hashCode ?? 0) ^
      (menuUrl?.hashCode ?? 0) ^
      (phone?.hashCode ?? 0) ^
      (brandColor?.hashCode ?? 0) ^
      (instagramUrl?.hashCode ?? 0) ^
      (websiteUrl?.hashCode ?? 0) ^
      gamificationSettings.hashCode;

  @override
  String toString() =>
      'Commerce(id: $id, name: $name, status: $subscriptionStatus)';
}
