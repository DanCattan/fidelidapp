// lib/presentation/widgets/achievements_modal.dart
import 'dart:ui';

import 'package:fidelidapp/domain/entities/achievement.dart';
import 'package:fidelidapp/domain/entities/client.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

void showAchievementsModal(BuildContext context, Client? client) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return _AchievementsModalContent(client: client);
    },
  );
}

class _AchievementsModalContent extends StatelessWidget {
  const _AchievementsModalContent({required this.client});
  final Client? client;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            children: [
              const Gap(12),
              // Drag handle
              Container(
                width: 60,
                height: 6,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const Gap(24),
              Text(
                'Sala de Trofeos',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const Gap(8),
              Text(
                'Colecciona medallas al cumplir hitos',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Gap(24),
              Expanded(
                child: GridView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: Achievement.catalog.length,
                  itemBuilder: (context, index) {
                    final achievement = Achievement.catalog[index];
                    final isUnlocked =
                        client?.unlockedAchievements.contains(achievement.id) ??
                        false;

                    return _AchievementCard(
                      achievement: achievement,
                      isUnlocked: isUnlocked,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AchievementCard extends StatelessWidget {

  const _AchievementCard({required this.achievement, required this.isUnlocked});
  final Achievement achievement;
  final bool isUnlocked;

  @override
  Widget build(BuildContext context) {
    if (!isUnlocked) {
      // Locked state: Glassmorphism effect with subtle shadows
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(80),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withAlpha(30),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  offset: Offset(2, 2),
                  blurRadius: 6,
                  spreadRadius: 0,
                  blurStyle: BlurStyle.inner,
                ),
                BoxShadow(
                  color: Colors.white24,
                  offset: Offset(-2, -2),
                  blurRadius: 6,
                  spreadRadius: 0,
                  blurStyle: BlurStyle.inner,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.mode(
                Colors.black26,
                BlendMode.srcIn,
              ),
              child: Icon(
                achievement.iconData,
                size: 48,
                color: Colors.grey.shade400,
              ),
            ),
            const Gap(12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                achievement.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            const Gap(4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Text(
                achievement.description,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 9,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
          ],
        ),
          ),
        ),
      );
    }

    // Unlocked state
    final color = Color(
      int.parse(achievement.colorHex.replaceFirst('#', '0xFF')),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withAlpha(50), color.withAlpha(15)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withAlpha(80), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withAlpha(10),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(achievement.iconData, size: 48, color: color),
          const Gap(8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Text(
              achievement.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: color,
                fontSize: 12,
                height: 1.1,
              ),
            ),
          ),
          const Gap(4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6.0),
            child: Text(
              achievement.description,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade800,
                fontSize: 9,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
      ),
      ),
    );
  }
}
