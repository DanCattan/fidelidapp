// lib/presentation/screens/commerce/commerce_notifications_screen.dart
// ─────────────────────────────────────────────────────────────────────────────
// Notifications screen for the Commerce role.
// Shows each scan/redeem event as a structured notification card.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifications_notifier.dart';
import 'package:fidelidapp/presentation/viewmodels/commerce/commerce_notifier.dart';
import 'package:fidelidapp/presentation/widgets/app_empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

class CommerceNotificationsScreen extends ConsumerWidget {
  const CommerceNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(commerceNotificationsProvider);
    final commerce = ref.watch(currentCommerceProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: const Text(
          'Actividad del Local',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (commerce != null)
            TextButton(
              onPressed: () => ref
                  .read(commerceNotificationsWriterProvider.notifier)
                  .markAllAsRead(commerce.id),
              child: const Text('Todo leído'),
            ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (notifications) {
          if (notifications.isEmpty) {
            return const AppEmptyState(
              icon: Icons.storefront_rounded,
              title: 'Sin actividad reciente',
              message: 'Los escaneos y canjes de tus clientes aparecerán aquí en tiempo real.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const Gap(10),
            itemBuilder: (ctx, i) {
              final n = notifications[i];
              return _CommerceNotifTile(
                notification: n,
                onTap: () {
                  if (!n.isRead && commerce != null) {
                    ref
                        .read(commerceNotificationsWriterProvider.notifier)
                        .markAsRead(commerce.id, n.id);
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _CommerceNotifTile extends StatelessWidget {
  const _CommerceNotifTile({
    required this.notification,
    required this.onTap,
  });
  final CommerceNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final isEarn = notification.type == 'earn';
    final iconData =
        isEarn ? Icons.star_rounded : Icons.card_giftcard_rounded;
    final iconColor = isEarn ? cs.primary : Colors.orange;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: notification.isRead
              ? cs.surface
              : cs.primaryContainer.withAlpha(25),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: notification.isRead
                ? cs.outlineVariant.withAlpha(60)
                : iconColor.withAlpha(80),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withAlpha(25),
                shape: BoxShape.circle,
              ),
              child: Icon(iconData, color: iconColor, size: 20),
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontWeight: notification.isRead
                                ? FontWeight.w600
                                : FontWeight.w900,
                            fontSize: 14,
                            color: notification.isRead
                                ? cs.onSurface
                                : cs.onSurface,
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
                  const Gap(3),
                  Text(
                    notification.body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.outline,
                    ),
                  ),
                  const Gap(6),
                  Text(
                    _formatTime(notification.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.outline.withAlpha(140),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    return DateFormat('dd MMM, hh:mm a').format(dt);
  }
}
