import 'package:fidelidapp/core/theme/app_colors.dart';
import 'package:fidelidapp/domain/entities/client.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

void showConquestStatsModal(BuildContext context, Client client) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => ConquestStatsModal(client: client),
  );
}

class ConquestStatsModal extends StatelessWidget {
  final Client client;

  const ConquestStatsModal({super.key, required this.client});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visited = client.visitedCategories;
    final numVisited = visited.length;

    // Calculate multiplier and next goal
    double currentMultiplier = 1.0;
    int nextGoal = 3;
    if (numVisited >= 5) {
      currentMultiplier = 2.0;
      nextGoal = 5; // Maxed
    } else if (numVisited >= 3) {
      currentMultiplier = 1.5;
      nextGoal = 5;
    }

    final progress = (numVisited / nextGoal).clamp(0.0, 1.0);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withAlpha(20),
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.accent.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.explore_rounded, color: AppColors.accent, size: 28),
              ),
              const Gap(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ruta del Cazador',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Text(
                      'Explora diferentes rubros para subir de nivel más rápido.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Gap(32),

          // Multiplier Progress
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withAlpha(50),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: theme.colorScheme.outlineVariant.withAlpha(50)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Multiplicador de Experiencia',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: currentMultiplier > 1.0 ? AppColors.success.withAlpha(30) : theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'x${currentMultiplier.toStringAsFixed(1)}',
                        style: TextStyle(
                          color: currentMultiplier > 1.0 ? AppColors.success : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const Gap(16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 12,
                    backgroundColor: theme.colorScheme.outlineVariant.withAlpha(50),
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                  ),
                ),
                const Gap(12),
                Text(
                  numVisited >= 5 
                    ? '¡Has alcanzado el multiplicador máximo!' 
                    : 'Visita ${nextGoal - numVisited} rubro(s) nuevo(s) para el multiplicador x${nextGoal == 3 ? "1.5" : "2.0"}',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
                ),
              ],
            ),
          ),

          const Gap(32),
          Text(
            'Rubros Conocidos',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const Gap(16),
          
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.85,
              children: [
                _buildCategoryItem(context, 'Cafetería', Icons.coffee_rounded, visited),
                _buildCategoryItem(context, 'Restaurante', Icons.restaurant_rounded, visited),
                _buildCategoryItem(context, 'Joyería', Icons.diamond_rounded, visited),
                _buildCategoryItem(context, 'Ropa', Icons.checkroom_rounded, visited),
                _buildCategoryItem(context, 'Tecnología', Icons.devices_rounded, visited),
                _buildCategoryItem(context, 'Salud', Icons.health_and_safety_rounded, visited),
                _buildCategoryItem(context, 'Panadería', Icons.bakery_dining_rounded, visited),
              ],
            ),
          ),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Entendido', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const Gap(16),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(BuildContext context, String name, IconData icon, List<String> visited) {
    final theme = Theme.of(context);
    final isVisited = visited.any((v) => v.toLowerCase() == name.toLowerCase());

    return Container(
      decoration: BoxDecoration(
        color: isVisited ? AppColors.accent.withAlpha(15) : theme.colorScheme.surfaceContainerHighest.withAlpha(50),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isVisited ? AppColors.accent.withAlpha(50) : theme.colorScheme.outlineVariant.withAlpha(30),
          width: isVisited ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 32,
            color: isVisited ? AppColors.accent : theme.colorScheme.outline,
          ),
          const Gap(12),
          Text(
            name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isVisited ? FontWeight.bold : FontWeight.normal,
              color: isVisited ? theme.colorScheme.onSurface : theme.colorScheme.outline,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
