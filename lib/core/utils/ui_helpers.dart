// lib/core/utils/ui_helpers.dart
import 'package:flutter/material.dart';

class UiHelpers {
  /// Resolves material icon name from a string identifier (e.g. from Firebase).
  static IconData getStampIconData(String? iconName) {
    if (iconName == null) return Icons.star_rounded;
    switch (iconName) {
      case 'local_cafe':
        return Icons.local_cafe_rounded;
      case 'ramen_dining':
        return Icons.ramen_dining_rounded;
      case 'icecream':
        return Icons.icecream_rounded;
      case 'checkroom':
        return Icons.checkroom_rounded;
      case 'sports_bar':
        return Icons.sports_bar_rounded;
      default:
        return Icons.star_rounded;
    }
  }

  /// Converts a standard Hex string (e.g. 'D84315' or '#D84315') into a Flutter Color object.
  static Color getColorFromHex(String? hex) {
    if (hex == null || hex.isEmpty) return Colors.blue;
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) {
      buffer.write('ff'); // Set alpha to 255 if missing
    }
    buffer.write(hex.replaceFirst('#', ''));
    final val = int.tryParse(buffer.toString(), radix: 16);
    return val != null ? Color(val) : Colors.blue;
  }
}
