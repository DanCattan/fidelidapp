// lib/presentation/viewmodels/notification/notification_notifier.dart
import 'package:fidelidapp/core/di/injection.dart';
import 'package:fidelidapp/domain/entities/client_notification.dart';
import 'package:fidelidapp/domain/repositories/i_notification_repository.dart';
import 'package:fidelidapp/presentation/viewmodels/auth/auth_notifier.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'notification_notifier.g.dart';

@riverpod
class ClientNotifications extends _$ClientNotifications {
  @override
  Stream<List<ClientNotification>> build() {
    final user = ref.watch(authProvider).value;
    if (user == null) return Stream.value([]);

    return ref
        .read(notificationRepositoryProvider)
        .getNotifications(user.id, isCommerce: user.isCommerce);
  }

  Future<void> addNotification({
    required String title,
    required String body,
    required NotificationType type,
    String? relatedId,
  }) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;

    final notification = ClientNotification(
      id: const Uuid().v4(),
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now(),
      relatedId: relatedId,
    );

    await ref
        .read(notificationRepositoryProvider)
        .addNotification(user.id, notification, isCommerce: user.isCommerce);
  }

  Future<void> markAsRead(String notificationId) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;
    await ref
        .read(notificationRepositoryProvider)
        .markAsRead(user.id, notificationId, isCommerce: user.isCommerce);
  }

  Future<void> markAllAsRead() async {
    final user = ref.read(authProvider).value;
    if (user == null) return;
    await ref
        .read(notificationRepositoryProvider)
        .markAllAsRead(user.id, isCommerce: user.isCommerce);
  }

  Future<void> deleteNotification(String notificationId) async {
    final user = ref.read(authProvider).value;
    if (user == null) return;
    await ref
        .read(notificationRepositoryProvider)
        .deleteNotification(user.id, notificationId, isCommerce: user.isCommerce);
  }
}

@riverpod
INotificationRepository notificationRepository(Ref ref) {
  return getIt<INotificationRepository>();
}

@riverpod
int unreadNotificationsCount(Ref ref) {
  final notifications = ref.watch(clientNotificationsProvider).value ?? [];
  return notifications.where((n) => !n.isRead).length;
}
