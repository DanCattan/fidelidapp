// lib/domain/entities/client_tier.dart
/// Loyalty tier for a [Client], determined by total accumulated points.
enum ClientTier {
  /// 0–99 points. (Formerly novato)
  bronze,

  /// 100–299 points. (Formerly explorador)
  silver,

  /// 300–1,499 points. (Formerly oro)
  gold,

  /// 1,500–5,999 points. (Formerly platino)
  platinum,

  /// 6,000–11,999 points. (Formerly diamante)
  diamond,

  /// 12,000+ points. (Formerly leyenda)
  legend;

  /// Determines the tier for a given [points] total.
  static ClientTier fromPoints(int points) {
    if (points >= 12000) return ClientTier.legend;
    if (points >= 6000)  return ClientTier.diamond;
    if (points >= 1500)  return ClientTier.platinum;
    if (points >= 300)   return ClientTier.gold;
    if (points >= 100)   return ClientTier.silver;
    return ClientTier.bronze;
  }

  /// Parses from Firestore string.
  static ClientTier fromString(String value) => switch (value.toLowerCase()) {
        'legend'     || 'leyenda'    => ClientTier.legend,
        'diamond'    || 'diamante'   => ClientTier.diamond,
        'platinum'   || 'platino'    => ClientTier.platinum,
        'gold'       || 'oro'        => ClientTier.gold,
        'silver'     || 'explorador' => ClientTier.silver,
        'bronze'     || 'novato'     => ClientTier.bronze,
        _            => ClientTier.bronze,
      };

  /// Serializes to Firestore string.
  String get value => name;

  /// Human-readable label.
  String get label => switch (this) {
        ClientTier.bronze   => 'Iniciado',
        ClientTier.silver   => 'Explorador',
        ClientTier.gold     => 'Oro',
        ClientTier.platinum => 'Platino',
        ClientTier.diamond  => 'Diamante',
        ClientTier.legend   => 'Leyenda',
      };

  /// Minimum points for this tier.
  int get minPoints => switch (this) {
        ClientTier.bronze   => 0,
        ClientTier.silver   => 100,
        ClientTier.gold     => 300,
        ClientTier.platinum => 1500,
        ClientTier.diamond  => 6000,
        ClientTier.legend   => 12000,
      };

  /// Points required for the NEXT tier. Zero if Legend.
  int get nextTierPoints => switch (this) {
        ClientTier.bronze   => 100,
        ClientTier.silver   => 300,
        ClientTier.gold     => 1500,
        ClientTier.platinum => 6000,
        ClientTier.diamond  => 12000,
        ClientTier.legend   => 0,
      };
}
