// lib/domain/entities/client.dart
// ─────────────────────────────────────────────────────────────────────────────
// Client entity — a loyalty program participant.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/domain/entities/client_tier.dart';

/// A client (customer) participating in one or more loyalty programs.
class Client {
  /// Creates a [Client].
  const Client({
    required this.id,
    required this.userId,
    required this.displayName,
    required this.email,
    required this.totalPoints,
    required this.tier,
    required this.joinedAt,
    this.firstName,
    this.lastName,
    this.phone,
    this.birthDate,
    this.photoUrl,
    this.unlockedAchievements = const [],
    this.visitedCategories = const [],
    this.lastSeenTier,
  });

  /// Firestore document ID (same as [userId] for simplicity).
  final String id;

  /// Firebase Auth UID linked to this client profile.
  final String userId;

  /// Client display name (often a quick fallback or nickname).
  final String displayName;

  /// Client email.
  final String email;

  /// Total accumulated points across all programs.
  final int totalPoints;

  /// Current loyalty tier based on [totalPoints].
  final ClientTier tier;

  /// Date the client joined the platform.
  final DateTime joinedAt;

  // ── Extended Profile Fields ──
  final String? firstName;
  final String? lastName;
  final String? phone;
  final DateTime? birthDate;

  /// Optional profile photo URL.
  final String? photoUrl;

  /// List of IDs for unlocked achievements.
  final List<String> unlockedAchievements;

  /// List of unique categories the user has visited for the Hybrid EXP Model.
  final List<String> visitedCategories;

  /// The last tier the user has seen the animation for.
  final String? lastSeenTier;

  /// Indicates if the user has completed the basic personal data portion of their profile.
  bool get isProfileComplete =>
      firstName != null &&
      firstName!.trim().isNotEmpty &&
      lastName != null &&
      lastName!.trim().isNotEmpty &&
      phone != null &&
      phone!.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Client && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
