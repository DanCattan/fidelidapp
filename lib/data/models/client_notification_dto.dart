// lib/data/models/client_notification_dto.dart
import 'package:fidelidapp/domain/entities/client_notification.dart';
import 'package:json_annotation/json_annotation.dart';

part 'client_notification_dto.g.dart';

@JsonSerializable()
class ClientNotificationDto {
  factory ClientNotificationDto.fromJson(Map<String, dynamic> json) =>
      _$ClientNotificationDtoFromJson(json);

  const ClientNotificationDto({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    required this.isRead,
    this.relatedId,
  });

  factory ClientNotificationDto.fromEntity(ClientNotification n) {
    return ClientNotificationDto(
      id: n.id,
      title: n.title,
      body: n.body,
      type: n.type.name,
      createdAt: n.createdAt.toIso8601String(),
      isRead: n.isRead,
      relatedId: n.relatedId,
    );
  }

  final String id;
  final String title;
  final String body;
  final String type;
  
  @JsonKey(name: 'created_at')
  final String createdAt;
  
  @JsonKey(name: 'is_read')
  final bool isRead;
  
  @JsonKey(name: 'related_id')
  final String? relatedId;

  Map<String, dynamic> toJson() => _$ClientNotificationDtoToJson(this);

  ClientNotification toEntity() {
    return ClientNotification(
      id: id,
      title: title,
      body: body,
      type: NotificationTypeExtension.fromString(type),
      createdAt: DateTime.parse(createdAt),
      isRead: isRead,
      relatedId: relatedId,
    );
  }
}
