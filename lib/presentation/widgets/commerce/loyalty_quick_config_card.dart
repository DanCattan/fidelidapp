import 'package:fidelidapp/core/utils/ui_helpers.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/domain/entities/loyalty_program.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

class LoyaltyQuickConfigCard extends StatelessWidget {
  const LoyaltyQuickConfigCard({
    super.key,
    required this.commerce,
    required this.program,
    required this.onTap,
  });

  final Commerce commerce;
  final LoyaltyProgram? program;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    
    // Prioritize commerce brand color or program color
    final colorString = program?.brandColor ?? commerce.brandColor;
    final brandColor = colorString != null
        ? UiHelpers.getColorFromHex(colorString)
        : cs.primary;
        
    final iconData = UiHelpers.getStampIconData(program?.stampIcon ?? 'star');
    final totalStamps = program?.stampAmount ?? 10;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: brandColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: brandColor.withValues(alpha: 0.15), width: 1.5),
        ),
        child: Row(
          children: [
            // Left: Icon + Number
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: brandColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: brandColor.withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(iconData, color: Colors.white, size: 28),
            ),
            const Gap(16),
            
            // Middle: Text Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tarjeta de Sellos',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: brandColor.darken(0.3),
                    ),
                  ),
                  const Gap(2),
                  Row(
                    children: [
                      Text(
                        '$totalStamps',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: brandColor,
                        ),
                      ),
                      const Gap(6),
                      Text(
                        'sellos para recompensa',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Right: Arrow Button
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: brandColor.withValues(alpha: 0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                color: brandColor,
                size: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension ColorExtension on Color {
  Color darken([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(this);
    final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
    return hslDark.toColor();
  }
}
