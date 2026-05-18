// lib/presentation/screens/notifications/notifications_screen.dart
import 'package:fidelidapp/core/router/app_router.dart';
import 'package:fidelidapp/domain/entities/client_notification.dart';
import 'package:fidelidapp/domain/entities/commerce.dart';
import 'package:fidelidapp/presentation/viewmodels/gamification/gamification_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/notification/notification_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(clientNotificationsProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Notificaciones',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                ref.read(clientNotificationsProvider.notifier).markAllAsRead(),
            child: const Text('Marcar todo leido'),
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return const AppEmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'No tienes notificaciones',
              message: 'Tus hitos y premios aparecerán aquí.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const Gap(12),
            itemBuilder: (context, index) {
              final n = notifications[index];
              return _NotificationTile(notification: n);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}

class _NotificationTile extends ConsumerWidget {
  const _NotificationTile({required this.notification});
  final ClientNotification notification;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final IconData iconData;
    final Color iconColor;

    switch (notification.type) {
      case NotificationType.reward:
        iconData = Icons.card_giftcard_rounded;
        iconColor = Colors.pink;
        break;
      case NotificationType.surprise:
        iconData = Icons.card_giftcard_rounded;
        iconColor = Colors.purple;
        break;
      case NotificationType.donation:
        iconData = Icons.volunteer_activism_rounded;
        iconColor = Colors.teal;
        break;
      case NotificationType.levelUpGlobal:
        iconData = Icons.stars_rounded;
        iconColor = Colors.amber.shade700;
        break;
      case NotificationType.levelUpLocal:
        iconData = Icons.storefront_rounded;
        iconColor = Colors.blue;
        break;
      case NotificationType.achievement:
        iconData = Icons.emoji_events_rounded;
        iconColor = Colors.orange;
        break;
      case NotificationType.global:
        iconData = Icons.notifications_active_rounded;
        iconColor = colorScheme.primary;
        break;
    }

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(Icons.delete_outline, color: colorScheme.onErrorContainer),
      ),
      onDismissed: (_) {
        ref
            .read(clientNotificationsProvider.notifier)
            .deleteNotification(notification.id);
      },
      child: InkWell(
        onTap: () {
          if (!notification.isRead) {
            ref
                .read(clientNotificationsProvider.notifier)
                .markAsRead(notification.id);
          }

          if (notification.relatedId != null) {
            final commercesAsync = ref.read(gamifiedLobbyCommercesProvider);
            final commerces = commercesAsync.asData?.value ?? [];
            
            // Safe search
            Commerce? matched;
            for (final c in commerces) {
              if (c.id == notification.relatedId) {
                matched = c;
                break;
              }
            }
            
            if (matched != null && context.mounted) {
              context.push(AppRoutes.commerceDetail, extra: matched);
            }
          }
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: notification.isRead
                ? colorScheme.surface
                : colorScheme.primaryContainer.withAlpha(30),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: notification.isRead
                  ? colorScheme.outlineVariant.withAlpha(80)
                  : colorScheme.primary.withAlpha(80),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withAlpha(30),
                  shape: BoxShape.circle,
                ),
                child: notification.logoUrl != null
                    ? ClipOval(
                        child: Image.network(
                          notification.logoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Icon(iconData, color: iconColor, size: 24),
                        ),
                      )
                    : Icon(iconData, color: iconColor, size: 24),
              ),
              const Gap(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w900,
                              fontSize: 16,
                              color: notification.isRead
                                  ? colorScheme.onSurface
                                  : colorScheme.primary,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const Gap(4),
                    Text(
                      notification.body,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: notification.isRead
                            ? colorScheme.outline
                            : colorScheme.onSurface,
                      ),
                    ),
                    const Gap(8),
                    Text(
                      DateFormat(
                        'dd MMM, hh:mm a',
                      ).format(notification.createdAt),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.outline.withAlpha(150),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

