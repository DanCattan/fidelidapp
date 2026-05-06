// lib/domain/entities/client_notification.dart

enum NotificationType {
  reward,
  levelUpGlobal,
  levelUpLocal,
  achievement,
  surprise,
  donation,
  global
}

extension NotificationTypeExtension on NotificationType {
  String get value => name;

  static NotificationType fromString(String val) {
    return NotificationType.values.firstWhere(
      (e) => e.name == val,
      orElse: () => NotificationType.global,
    );
  }
}

class ClientNotification {
  const ClientNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.relatedId,
    this.logoUrl,
  });

  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? relatedId;
  final String? logoUrl;

  ClientNotification copyWith({
    String? id,
    String? title,
    String? body,
    NotificationType? type,
    DateTime? createdAt,
    bool? isRead,
    String? relatedId,
    String? logoUrl,
  }) {
    return ClientNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      relatedId: relatedId ?? this.relatedId,
      logoUrl: logoUrl ?? this.logoUrl,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClientNotification &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
