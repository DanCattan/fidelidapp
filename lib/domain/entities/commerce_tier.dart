// lib/domain/entities/commerce_tier.dart
// ─────────────────────────────────────────────────────────────────────────────
// Enum representing a user's Tier/Rank in a specific Commerce.
// ─────────────────────────────────────────────────────────────────────────────

/// Represents the ranking level a user has achieved in a specific commerce
/// based on their accumulated Experience Points (EXP).
enum CommerceTier {
  bronze('bronze', 'Iniciado'),
  silver('silver', 'Frecuente'),
  gold('gold', 'Leal'),
  diamond('diamond', 'VIP');

  /// Creates a [CommerceTier].
  const CommerceTier(this.value, this.label);

  /// String representation used in Firestore.
  final String value;

  /// User-facing label.
  final String label;

  /// Returns the [CommerceTier] corresponding to the given experience points.
  /// Used for UI consistency and manual seeding sync.
  factory CommerceTier.fromExp(int exp) {
    if (exp >= 300) return CommerceTier.diamond;
    if (exp >= 150) return CommerceTier.gold;
    if (exp >= 50) return CommerceTier.silver;
    return CommerceTier.bronze;
  }

  /// Parses a string into a [CommerceTier], defaulting to bronze if unknown.
  factory CommerceTier.fromString(String value) {
    return CommerceTier.values.firstWhere(
      (t) => t.value == value.toLowerCase(),
      orElse: () => CommerceTier.bronze,
    );
  }
  /// Returns standard fallback benefits for this tier if the merchant hasn't configured them.
  List<String> getFallbackBenefits() {
    return switch (this) {
      CommerceTier.bronze => [
          'Acumulación base de puntos (EXP).',
          'Acceso a recompensas iniciales.',
        ],
      CommerceTier.silver => [
          'Multiplicador de EXP ligeramente superior.',
          'Acceso a promociones exclusivas de nivel Plata.',
        ],
      CommerceTier.gold => [
          'Multiplicador de EXP avanzado.',
          'Regalo sorpresa en tu cumpleaños.',
          'Canje prioritario de premios.',
        ],
      CommerceTier.diamond => [
          'Máximo multiplicador de puntos.',
          'Atención preferencial y fila rápida.',
          'Acceso a eventos y premios VIP exclusivos.',
        ],
    };
  }
}
