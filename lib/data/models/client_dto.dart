// lib/data/models/client_dto.dart
// ─────────────────────────────────────────────────────────────────────────────
// DTO for [Client]. Serializes to/from Firestore `clients/` collection.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/client.dart';
import 'package:fidelidapp/domain/entities/client_tier.dart';
import 'package:json_annotation/json_annotation.dart';

part 'client_dto.g.dart';

/// Firestore DTO for a document in the `clients/` collection.
@JsonSerializable()
class ClientDto {

  factory ClientDto.fromJson(Map<String, dynamic> json) =>
      _$ClientDtoFromJson(json);

  /// Creates a [ClientDto] from a [Client] entity.
  factory ClientDto.fromEntity(Client c) => ClientDto(
    id: c.id,
    userId: c.userId,
    displayName: c.displayName,
    email: c.email,
    totalPoints: c.totalPoints,
    tier: c.tier.value,
    joinedAt: c.joinedAt.toIso8601String(),
    firstName: c.firstName,
    lastName: c.lastName,
    phone: c.phone,
    birthDate: c.birthDate?.toIso8601String(),
    photoUrl: c.photoUrl,
    unlockedAchievements: c.unlockedAchievements,
    visitedCategories: c.visitedCategories,
    lastSeenTier: c.lastSeenTier,
  );
  
  /// Creates a [ClientDto].
  const ClientDto({
    this.id,
    this.userId,
    this.displayName,
    this.email,
    this.totalPoints,
    this.tier,
    this.joinedAt,
    this.firstName,
    this.lastName,
    this.phone,
    this.birthDate,
    this.photoUrl,
    this.unlockedAchievements = const [],
    this.visitedCategories = const [],
    this.lastSeenTier,
  });

  final String? id;

  @JsonKey(name: 'user_id')
  final String? userId;

  @JsonKey(name: 'display_name')
  final String? displayName;

  final String? email;

  @JsonKey(name: 'total_points')
  final int? totalPoints;

  /// Tier string: 'bronze' | 'silver' | 'gold' | 'platinum'
  final String? tier;

  @JsonKey(name: 'joined_at')
  final String? joinedAt;

  @JsonKey(name: 'first_name')
  final String? firstName;

  @JsonKey(name: 'last_name')
  final String? lastName;

  final String? phone;

  @JsonKey(name: 'birth_date')
  final String? birthDate;

  @JsonKey(name: 'photo_url')
  final String? photoUrl;

  @JsonKey(name: 'unlocked_achievements', defaultValue: [])
  final List<String> unlockedAchievements;

  @JsonKey(name: 'visited_categories', defaultValue: [])
  final List<String> visitedCategories;

  @JsonKey(name: 'last_seen_tier')
  final String? lastSeenTier;

  Map<String, dynamic> toJson() => _$ClientDtoToJson(this);

  /// Maps to [Client] domain entity.
  Client toEntity() {
    final points = totalPoints ?? 0;
    return Client(
      id: id ?? '',
      userId: userId ?? '',
      displayName: displayName ?? 'Usuario',
      email: email ?? '',
      totalPoints: points,
      tier: ClientTier.fromPoints(points),
      joinedAt: joinedAt != null ? (DateTime.tryParse(joinedAt!) ?? DateTime.now()) : DateTime.now(),
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      birthDate: birthDate != null ? DateTime.tryParse(birthDate!)?.toUtc() : null,
      photoUrl: photoUrl,
      unlockedAchievements: unlockedAchievements,
      visitedCategories: visitedCategories,
      lastSeenTier: lastSeenTier,
    );
  }
}
