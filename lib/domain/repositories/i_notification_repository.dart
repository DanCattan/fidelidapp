// lib/domain/repositories/i_notification_repository.dart
import 'package:fidelidapp/domain/entities/client_notification.dart';

abstract class INotificationRepository {
  /// Streams notifications for a specific user.
  Stream<List<ClientNotification>> getNotifications(String userId, {bool isCommerce = false});

  /// Adds a new notification for a user.
  Future<void> addNotification(String userId, ClientNotification notification, {bool isCommerce = false});

  /// Marks a specific notification as read.
  Future<void> markAsRead(String userId, String notificationId, {bool isCommerce = false});

  /// Marks all notifications as read for a user.
  Future<void> markAllAsRead(String userId, {bool isCommerce = false});

  /// Deletes a specific notification.
  Future<void> deleteNotification(String userId, String notificationId, {bool isCommerce = false});
}
