// lib/domain/entities/card_customization.dart

/// Configuration for advanced visual customization of the loyalty card.
class CardCustomization {
  /// Creates a [CardCustomization].
  const CardCustomization({
    this.skinId,
    this.customStampUrl,
    this.backgroundType,
    this.holographicEnabled = false,
    this.auraStyle = 'solar',
  });

  /// ID of predefined texture/skin (Lite: simple, Pro: advanced).
  final String? skinId;

  /// URL of external image for the stamp (PRO ONLY).
  final String? customStampUrl;

  /// 'solid', 'gradient', 'mesh', 'image' (PRO ONLY).
  final String? backgroundType;

  /// Whether the tilt-responsive holographic effect is active (PRO ONLY).
  final bool holographicEnabled;

  /// 'solar', 'neon', 'ethereal'.
  final String auraStyle;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardCustomization &&
          runtimeType == other.runtimeType &&
          skinId == other.skinId &&
          customStampUrl == other.customStampUrl &&
          backgroundType == other.backgroundType &&
          holographicEnabled == other.holographicEnabled &&
          auraStyle == other.auraStyle;

  @override
  int get hashCode =>
      skinId.hashCode ^
      customStampUrl.hashCode ^
      backgroundType.hashCode ^
      holographicEnabled.hashCode ^
      auraStyle.hashCode;

  /// Creates a copy of this [CardCustomization] with the given fields replaced with new values.
  CardCustomization copyWith({
    String? skinId,
    String? customStampUrl,
    String? backgroundType,
    bool? holographicEnabled,
    String? auraStyle,
  }) {
    return CardCustomization(
      skinId: skinId ?? this.skinId,
      customStampUrl: customStampUrl ?? this.customStampUrl,
      backgroundType: backgroundType ?? this.backgroundType,
      holographicEnabled: holographicEnabled ?? this.holographicEnabled,
      auraStyle: auraStyle ?? this.auraStyle,
    );
  }
}
