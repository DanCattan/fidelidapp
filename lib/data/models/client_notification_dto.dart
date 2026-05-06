// lib/data/models/client_notification_dto.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fidelidapp/domain/entities/client_notification.dart';
import 'package:json_annotation/json_annotation.dart';

part 'client_notification_dto.g.dart';

@JsonSerializable()
class ClientNotificationDto {
  factory ClientNotificationDto.fromJson(Map<String, dynamic> json) {
    if (json['created_at'] is Timestamp) {
      json['created_at'] = (json['created_at'] as Timestamp).toDate().toIso8601String();
    } else if (json['created_at'] == null) {
      json['created_at'] = DateTime.now().toIso8601String();
    }
    return _$ClientNotificationDtoFromJson(json);
  }

  const ClientNotificationDto({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    required this.isRead,
    this.relatedId,
    this.logoUrl,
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
      logoUrl: n.logoUrl,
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

  @JsonKey(name: 'logo_url')
  final String? logoUrl;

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
      logoUrl: logoUrl,
    );
  }
}
