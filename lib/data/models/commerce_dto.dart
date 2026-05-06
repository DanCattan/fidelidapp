// lib/data/models/commerce_dto.dart
// ─────────────────────────────────────────────────────────────────────────────
// DTO for [Commerce]. Serializes to/from Firestore `commerces/` collection.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/data/models/gamification_settings_dto.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/gamification_settings.dart';
import 'package:fidelidapp/domain/entities/subscription_status.dart';
import 'package:fidelidapp/domain/entities/subscription_tier.dart';
import 'package:json_annotation/json_annotation.dart';

part 'commerce_dto.g.dart';

/// Firestore DTO for a document in the `commerces/` collection.
@JsonSerializable(explicitToJson: true)
class CommerceDto {
  factory CommerceDto.fromJson(Map<String, dynamic> json) =>
      _$CommerceDtoFromJson(json);

  /// Creates a [CommerceDto] from a [Commerce] entity.
  factory CommerceDto.fromEntity(Commerce c) => CommerceDto(
    id: c.id,
    ownerId: c.ownerId,
    name: c.name,
    category: c.category,
    subscriptionStatus: c.subscriptionStatus.value,
    subscriptionTier: c.subscriptionTier.value,
    subscriptionExpiry: c.subscriptionExpiry.toIso8601String(),
    createdAt: c.createdAt.toIso8601String(),
    logoUrl: c.logoUrl,
    description: c.description,
    city: c.city,
    address: c.address,
    latitude: c.latitude,
    longitude: c.longitude,
    rating: c.rating,
    bannerUrl: c.bannerUrl,
    openTime: c.openTime,
    closeTime: c.closeTime,
    acceptsDonations: c.acceptsDonations,
    hasPointsSystem: c.hasPointsSystem,
    likesCount: c.likesCount,
    totalCustomers: c.totalCustomers,
    gamificationSettings: GamificationSettingsDto.fromEntity(
      c.gamificationSettings,
    ),
    cooldownMinutes: c.cooldownMinutes,
    streakTimeoutDays: c.streakTimeoutDays,
    tierTimeoutDays: c.tierTimeoutDays,
    geofenceRadius: c.geofenceRadius,
    geofenceActive: c.geofenceActive,
    openingHours: c.openingHours,
    menuUrl: c.menuUrl,
    phone: c.phone,
    brandColor: c.brandColor,
    instagramUrl: c.instagramUrl,
    websiteUrl: c.websiteUrl,
  );

  /// Creates a [CommerceDto].
  const CommerceDto({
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
    this.city,
    this.address,
    this.latitude,
    this.longitude,
    this.rating,
    this.bannerUrl,
    this.openTime,
    this.closeTime,
    this.acceptsDonations,
    this.hasPointsSystem,
    this.likesCount,
    this.totalCustomers,
    this.totalRedemptions,
    this.gamificationSettings,
    this.cooldownMinutes,
    this.streakTimeoutDays,
    this.tierTimeoutDays,
    this.geofenceRadius,
    this.geofenceActive,
    this.openingHours,
    this.menuUrl,
    this.phone,
    this.brandColor,
    this.instagramUrl,
    this.websiteUrl,
  });

  final String? id;

  @JsonKey(name: 'owner_id')
  final String? ownerId;

  final String? name;
  final String? category;

  @JsonKey(name: 'subscription_status', defaultValue: 'expired')
  final String? subscriptionStatus;

  @JsonKey(name: 'subscription_tier', defaultValue: 'lite')
  final String? subscriptionTier;

  @JsonKey(name: 'subscription_expiry')
  final String? subscriptionExpiry;

  @JsonKey(name: 'created_at')
  final String? createdAt;

  @JsonKey(name: 'logo_url')
  final String? logoUrl;

  final String? description;

  final String? city;
  final String? address;
  final double? latitude;
  final double? longitude;
  final double? rating;

  @JsonKey(name: 'banner_url')
  final String? bannerUrl;

  @JsonKey(name: 'open_time')
  final String? openTime;

  @JsonKey(name: 'close_time')
  final String? closeTime;

  @JsonKey(name: 'accepts_donations')
  final bool? acceptsDonations;

  @JsonKey(name: 'has_points_system')
  final bool? hasPointsSystem;

  @JsonKey(name: 'likes_count')
  final int? likesCount;

  @JsonKey(name: 'total_customers')
  final int? totalCustomers;

  @JsonKey(name: 'total_redemptions', defaultValue: 0)
  final int? totalRedemptions;

  @JsonKey(name: 'gamification_settings')
  final GamificationSettingsDto? gamificationSettings;

  @JsonKey(name: 'cooldown_minutes', defaultValue: 0)
  final int? cooldownMinutes;

  @JsonKey(name: 'streak_timeout_days', defaultValue: 3)
  final int? streakTimeoutDays;

  @JsonKey(name: 'tier_timeout_days', defaultValue: 30)
  final int? tierTimeoutDays;

  @JsonKey(name: 'geofence_radius', defaultValue: 200)
  final int? geofenceRadius;

  @JsonKey(name: 'geofence_active', defaultValue: false)
  final bool? geofenceActive;

  @JsonKey(name: 'opening_hours')
  final String? openingHours;

  @JsonKey(name: 'menu_url')
  final String? menuUrl;

  final String? phone;

  @JsonKey(name: 'brand_color')
  final String? brandColor;

  @JsonKey(name: 'instagram_url')
  final String? instagramUrl;

  @JsonKey(name: 'website_url')
  final String? websiteUrl;

  Map<String, dynamic> toJson() => _$CommerceDtoToJson(this);

  /// Maps to [Commerce] domain entity.
  Commerce toEntity() => Commerce(
    id: id ?? '',
    ownerId: ownerId ?? '',
    name: name ?? 'Sin Nombre',
    category: category ?? 'General',
    subscriptionStatus: SubscriptionStatus.fromString(subscriptionStatus ?? 'expired'),
    subscriptionTier: SubscriptionTier.fromString(subscriptionTier ?? 'lite'),
    subscriptionExpiry: DateTime.tryParse(subscriptionExpiry ?? '') ?? DateTime.now().add(const Duration(days: 365)),
    createdAt: DateTime.tryParse(createdAt ?? '') ?? DateTime.now(),
    logoUrl: logoUrl,
    description: description,
    city: city,
    address: address,
    latitude: latitude,
    longitude: longitude,
    rating: rating,
    bannerUrl: bannerUrl,
    openTime: openTime,
    closeTime: closeTime,
    acceptsDonations: acceptsDonations ?? false,
    hasPointsSystem: hasPointsSystem ?? false,
    likesCount: likesCount ?? 0,
    totalCustomers: totalCustomers ?? 0,
    totalRedemptions: totalRedemptions ?? 0,
    gamificationSettings:
        gamificationSettings?.toEntity() ?? const GamificationSettings(),
    cooldownMinutes: cooldownMinutes ?? 0,
    streakTimeoutDays: streakTimeoutDays ?? 3,
    tierTimeoutDays: tierTimeoutDays ?? 30,
    geofenceRadius: geofenceRadius ?? 200,
    geofenceActive: geofenceActive ?? false,
    openingHours: openingHours,
    menuUrl: menuUrl,
    phone: phone,
    brandColor: brandColor,
    instagramUrl: instagramUrl,
    websiteUrl: websiteUrl,
  );
}
