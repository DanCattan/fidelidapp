// lib/data/models/user_dto.dart
// ─────────────────────────────────────────────────────────────────────────────
// Data Transfer Object for [AppUser]. Serializes to/from Firestore JSON.
// Never exposed beyond the data layer — always converted to [AppUser] entity.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/app_user.dart';
import 'package:fidelidapp/domain/entities/user_role.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user_dto.g.dart';

/// Firestore DTO for a user document in the `users/` collection.
@JsonSerializable()
class UserDto {
  /// Deserializes from Firestore JSON map.
  factory UserDto.fromJson(Map<String, dynamic> json) =>
      _$UserDtoFromJson(json);

  /// Creates a [UserDto] from a domain [AppUser].
  factory UserDto.fromEntity(AppUser user) => UserDto(
    id: user.id,
    email: user.email,
    displayName: user.displayName,
    role: user.role.value,
    createdAt: user.createdAt.toIso8601String(),
    hasCompletedOnboarding: user.hasCompletedOnboarding,
    photoUrl: user.photoUrl,
  );

  /// Creates a [UserDto].
  const UserDto({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.createdAt,
    this.hasCompletedOnboarding,
    this.photoUrl,
  });

  /// Firebase Auth UID.
  final String id;

  /// User email.
  final String email;

  /// Display name.
  @JsonKey(name: 'display_name')
  final String displayName;

  /// Role string stored in Firestore ('commerce' | 'client').
  final String role;

  /// ISO 8601 UTC creation timestamp.
  @JsonKey(name: 'created_at')
  final String createdAt;

  /// Whether the user has seen the onboarding slides.
  @JsonKey(name: 'has_completed_onboarding')
  final bool? hasCompletedOnboarding;

  /// Optional profile photo URL.
  @JsonKey(name: 'photo_url')
  final String? photoUrl;

  /// Serializes to Firestore JSON map.
  Map<String, dynamic> toJson() => _$UserDtoToJson(this);

  /// Maps this DTO to a pure domain [AppUser] entity.
  AppUser toEntity() => AppUser(
    id: id,
    email: email,
    displayName: displayName,
    role: UserRole.fromString(role),
    createdAt: _parseDate(createdAt),
    hasCompletedOnboarding: hasCompletedOnboarding ?? true,
    photoUrl: photoUrl,
  );

  static DateTime _parseDate(String? value) {
    if (value == null) return DateTime.now();
    try {
      return DateTime.parse(value);
    } on Exception catch (_) {
      return DateTime.now();
    }
  }
}
