// lib/domain/entities/client_tier.dart
/// Loyalty tier for a [Client], determined by total accumulated points.
enum ClientTier {
  /// 0–99 points.
  novato,

  /// 100–299 points.
  explorador,

  /// 300–1,499 points.
  oro,

  /// 1,500–5,999 points.
  platino,

  /// 6,000–11,999 points.
  diamante,

  /// 12,000+ points.
  leyenda;

  /// Determines the tier for a given [points] total.
  static ClientTier fromPoints(int points) {
    if (points >= 12000) return ClientTier.leyenda;
    if (points >= 6000)  return ClientTier.diamante;
    if (points >= 1500)  return ClientTier.platino;
    if (points >= 300)   return ClientTier.oro;
    if (points >= 100)   return ClientTier.explorador;
    return ClientTier.novato;
  }

  /// Parses from Firestore string.
  static ClientTier fromString(String value) => switch (value.toLowerCase()) {
        'leyenda'    => ClientTier.leyenda,
        'diamante'   => ClientTier.diamante,
        'platino'    => ClientTier.platino,
        'oro'        => ClientTier.oro,
        'explorador' => ClientTier.explorador,
        'novato'     => ClientTier.novato,
        // Legacy support mapping to nearest existing
        'platinum'   => ClientTier.platino,
        'gold'       => ClientTier.oro,
        'silver'     => ClientTier.oro, // Map to Oro
        'bronze'     => ClientTier.novato, // Map to Iniciado (formerly Explorador)
        _            => ClientTier.novato,
      };

  /// Serializes to Firestore string.
  String get value => name;

  /// Human-readable label.
  String get label => switch (this) {
        ClientTier.novato     => 'Iniciado',
        ClientTier.explorador => 'Explorador',
        ClientTier.oro        => 'Oro',
        ClientTier.platino    => 'Platino',
        ClientTier.diamante   => 'Diamante',
        ClientTier.leyenda    => 'Leyenda',
      };

  /// Minimum points for this tier.
  int get minPoints => switch (this) {
        ClientTier.novato     => 0,
        ClientTier.explorador => 100,
        ClientTier.oro        => 300,
        ClientTier.platino    => 1500,
        ClientTier.diamante   => 6000,
        ClientTier.leyenda    => 12000,
      };

  /// Points required for the NEXT tier. Zero if Leyenda.
  int get nextTierPoints => switch (this) {
        ClientTier.novato     => 100,
        ClientTier.explorador => 300,
        ClientTier.oro        => 1500,
        ClientTier.platino    => 6000,
        ClientTier.diamante   => 12000,
        ClientTier.leyenda    => 0,
      };
}
