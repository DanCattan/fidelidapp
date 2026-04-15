import 'package:flutter/material.dart';

/// Represents a gamification milestone or medal that the user can unlock.
class Achievement {
  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconData,
    required this.colorHex,
  });

  final String id;
  final String title;
  final String description;
  final IconData iconData;
  final String colorHex;

  /// Global catalog of 30 available gamification medals.
  /// Categorized logically to prevent bugs.
  static const List<Achievement> catalog = [
    // ── 1. Primeros Pasos ──
    Achievement(
      id: 'rompehielo',
      title: 'Rompehielo',
      description: 'Obtén tu primer sello en cualquier programa local.',
      iconData: Icons.local_fire_department_rounded,
      colorHex: '#CD7F32', // Bronce
    ),
    Achievement(
      id: 'explorador',
      title: 'Explorador',
      description: 'Únete y empieza a coleccionar en 3 comercios diferentes.',
      iconData: Icons.explore_rounded,
      colorHex: '#4285F4', // Azul
    ),
    Achievement(
      id: 'decidido',
      title: 'Decidido',
      description: 'Únete a 5 programas de fidelidad distintos.',
      iconData: Icons.map_rounded,
      colorHex: '#4CAF50', // Verde
    ),
    Achievement(
      id: 'curioso',
      title: 'El Curioso',
      description: 'Entra a ver el detalle de un comercio por primera vez.',
      iconData: Icons.visibility_rounded,
      colorHex: '#9C27B0', // Morado
    ),
    Achievement(
      id: 'primer_canje',
      title: 'Primer Botín',
      description: 'Canjea tu primera recompensa con éxito.',
      iconData: Icons.card_giftcard_rounded,
      colorHex: '#E91E63', // Rosa
    ),
    Achievement(
      id: 'perfil_explorador',
      title: 'Perfil Explorador',
      description: 'Alcanza el rango Explorador en la app (100 Puntos Globales).',
      iconData: Icons.badge_rounded,
      colorHex: '#26A69A', // Teal
    ),

    // ── 2. Consistencia y Rachas ──
    Achievement(
      id: 'racha_chispa',
      title: 'Chispa',
      description: 'Alcanza una Racha de 2 visitas en un mismo local.',
      iconData: Icons.wb_incandescent_rounded,
      colorHex: '#FF9800', // Naranja
    ),
    Achievement(
      id: 'racha_fuego',
      title: 'En Llamas',
      description: 'Alcanza una Racha de 5 visitas manteniendo la constancia.',
      iconData: Icons.whatshot_rounded,
      colorHex: '#FF5722', // Deep Orange
    ),
    Achievement(
      id: 'racha_volcan',
      title: 'Volcánico',
      description: 'Alcanza una increíble Racha de 10 visitas. ¡Imparable!',
      iconData: Icons.volcano_rounded,
      colorHex: '#D32F2F', // Rojo oscuro
    ),
    Achievement(
      id: 'doble_nada',
      title: 'Doble o Nada',
      description: 'Recibe 2 sellos el mismo día.',
      iconData: Icons.looks_two_rounded,
      colorHex: '#00BCD4', // Cyan
    ),
    Achievement(
      id: 'fin_semana',
      title: 'Fin de Semana',
      description: 'Realiza un canjeo un sábado o domingo.',
      iconData: Icons.weekend_rounded,
      colorHex: '#8BC34A', // Light green
    ),
    Achievement(
      id: 'reloj_suizo',
      title: 'Reloj Suizo',
      description: 'Obtén dos sellos exactamente a la misma hora en distintos días.',
      iconData: Icons.watch_later_rounded,
      colorHex: '#607D8B', // Blue Grey
    ),

    // ── 3. Acumulación de Sellos ──
    Achievement(
      id: 'coleccionista',
      title: 'Coleccionista',
      description: 'Acumula un total de 10 sellos en toda tu cuenta.',
      iconData: Icons.library_add_check_rounded,
      colorHex: '#C0C0C0', // Plata
    ),
    Achievement(
      id: 'fanatico',
      title: 'Fanático',
      description: 'Llega a los 50 sellos totales. Eres un experto.',
      iconData: Icons.stars_rounded,
      colorHex: '#FFD700', // Oro
    ),
    Achievement(
      id: 'leyenda_viva',
      title: 'Leyenda Viva',
      description: 'Impresionante: 100 sellos en tu historial.',
      iconData: Icons.diamond_rounded,
      colorHex: '#E040FB', // Purple Accent
    ),
    Achievement(
      id: 'dedos_magicos',
      title: 'Dedos Mágicos',
      description: 'Una locura: 250 sellos acumulados.',
      iconData: Icons.celebration_rounded,
      colorHex: '#FF4081', // Pink Accent
    ),
    Achievement(
      id: 'mitad_camino',
      title: 'A Medio Camino',
      description: 'Llena la mitad de una tarjeta de fidelidad.',
      iconData: Icons.data_usage_rounded,
      colorHex: '#009688', // Teal
    ),
    Achievement(
      id: 'comprador_compulsivo',
      title: 'Siempre Presente',
      description: 'Has reclamado un total de 10 recompensas.',
      iconData: Icons.shopping_bag_rounded,
      colorHex: '#795548', // Brown
    ),

    // ── 4. Lealtad a Locales ──
    Achievement(
      id: 'local_confianza',
      title: 'Local de Confianza',
      description: 'Alcanza el Nivel VIP en cualquier establecimiento.',
      iconData: Icons.verified_rounded,
      colorHex: '#FFC107', // Amber
    ),
    Achievement(
      id: 'vecino_ejemplar',
      title: 'Vecino Ejemplar',
      description: 'Alcanza el Nivel VIP en 3 locales diferentes.',
      iconData: Icons.location_city_rounded,
      colorHex: '#3F51B5', // Indigo
    ),
    Achievement(
      id: 'sediento',
      title: 'Sediento',
      description: 'Canjea 5 recompensas en un mismo comercio.',
      iconData: Icons.local_drink_rounded,
      colorHex: '#03A9F4', // Light Blue
    ),
    Achievement(
      id: 'devastador',
      title: 'Devastador',
      description: 'Canjea 20 recompensas en un mismo comercio.',
      iconData: Icons.restaurant_menu_rounded,
      colorHex: '#F44336', // Rojo
    ),
    Achievement(
      id: 'amor_ciego',
      title: 'Amor Ciego',
      description: 'Mantén una racha de 5 en dos o más comercios simultáneamente.',
      iconData: Icons.favorite_rounded,
      colorHex: '#E91E63', // Pink
    ),
    Achievement(
      id: 'rey_barrio',
      title: 'Rey del Barrio',
      description: 'Logra el máximo de experiencia posible en un programa local.',
      iconData: Icons.castle_rounded,
      colorHex: '#512DA8', // Deep Purple
    ),

    // ── 5. Eventos y Nivel Global ──
    Achievement(
      id: 'rango_elite',
      title: 'Élite',
      description: 'Llega al rango global Oro.',
      iconData: Icons.military_tech_rounded,
      colorHex: '#FFB300', // Gold Dark
    ),
    Achievement(
      id: 'rango_inmortal',
      title: 'Inmortal',
      description: 'Llega al prestigioso rango global Platino.',
      iconData: Icons.security_rounded,
      colorHex: '#00BCD4', // Cyan
    ),
    Achievement(
      id: 'rango_suprema',
      title: 'Suprema',
      description: 'Alcanza el rango Leyenda Global participando activamente.',
      iconData: Icons.auto_awesome_rounded,
      colorHex: '#FF6F00', // Amber Dark
    ),
    Achievement(
      id: 'madrugador',
      title: 'Madrugador',
      description: 'Gana un sello antes de las 10:00 AM.',
      iconData: Icons.wb_sunny_rounded,
      colorHex: '#FFEB3B', // Yelllow
    ),
    Achievement(
      id: 'buho',
      title: 'Búho Nocturno',
      description: 'Gana un sello después de las 9:00 PM.',
      iconData: Icons.nights_stay_rounded,
      colorHex: '#1A237E', // Indigo Dark
    ),
    Achievement(
      id: 'centurion',
      title: 'Centurión',
      description: 'Supera los 10,000 Puntos Globales totales en tu cuenta.',
      iconData: Icons.shield_rounded,
      colorHex: '#B71C1C', // Red Dark
    ),
  ];

  /// Find an achievement by ID.
  static Achievement? getById(String id) {
    try {
      return catalog.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }
}
